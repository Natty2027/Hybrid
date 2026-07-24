import Foundation
import StoreKit

/// Single source of truth for what the user has access to.
///
/// Merges two streams that most implementations keep separate and then get
/// out of sync:
///
/// 1. StoreKit entitlements (`Transaction.currentEntitlements`).
/// 2. Externally purchased entitlements synced from your backend.
///
/// A user who bought on your website and then reinstalls the app has no
/// StoreKit transaction at all. If your entitlement check only reads StoreKit,
/// that user is locked out of something they paid for. This is the single most
/// common bug in hybrid monetization and it produces refund requests.
@MainActor
@Observable
public final class EntitlementStore {

    public private(set) var active: [Entitlement: EntitlementState] = [:]
    public private(set) var isLoading = false
    public private(set) var lastError: MonetizationError?

    /// Maps a StoreKit product identifier to the entitlement it unlocks.
    /// Owned by you; keep it next to your product configuration.
    public typealias ProductMapping = (String) -> Entitlement?

    /// Fetches entitlements bought outside the App Store. Return an empty array
    /// if you do not sell externally.
    public typealias ExternalSync = @Sendable () async throws -> [EntitlementState]

    private let productMapping: ProductMapping
    private let externalSync: ExternalSync?
    @ObservationIgnored
    private nonisolated(unsafe) var updatesTask: Task<Void, Never>?

    public init(
        productMapping: @escaping ProductMapping,
        externalSync: ExternalSync? = nil
    ) {
        self.productMapping = productMapping
        self.externalSync = externalSync
    }

    /// Start at launch, before any paywall can be shown.
    public func start() {
        updatesTask = Task { [weak self] in
            // Must be listening before any purchase completes, or an
            // interrupted purchase finishing in the background is dropped.
            for await update in Transaction.updates {
                guard let self else { return }
                if case .verified(let transaction) = update {
                    await transaction.finish()
                    await self.refresh()
                }
            }
        }
        Task { await refresh() }
    }

    public func refresh() async {
        isLoading = true
        defer { isLoading = false }

        var merged: [Entitlement: EntitlementState] = [:]

        // 1. StoreKit
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else {
                // Unverified transactions are ignored, not trusted. A jailbroken
                // device can inject these.
                continue
            }
            guard let entitlement = productMapping(transaction.productID) else { continue }
            if let expiration = transaction.expirationDate, expiration < Date() { continue }

            merged[entitlement] = EntitlementState(
                entitlement: entitlement,
                source: .appStore,
                expirationDate: transaction.expirationDate,
                isInGracePeriod: false,
                willRenew: transaction.revocationDate == nil
            )
        }

        // 2. External purchases from your backend.
        if let externalSync {
            do {
                for state in try await externalSync() {
                    // Prefer whichever grants access longer. A user who bought
                    // both should not lose the better one.
                    if let existing = merged[state.entitlement] {
                        merged[state.entitlement] = betterOf(existing, state)
                    } else {
                        merged[state.entitlement] = state
                    }
                }
                lastError = nil
            } catch {
                // Do not wipe StoreKit entitlements because the backend is down.
                // Degrade to what StoreKit knows and surface the error quietly.
                lastError = .externalSyncFailed(error.localizedDescription)
            }
        }

        active = merged.filter { $0.value.isActive }
    }

    public func hasAccess(to entitlement: Entitlement) -> Bool {
        active[entitlement]?.isActive ?? false
    }

    public func state(for entitlement: Entitlement) -> EntitlementState? {
        active[entitlement]
    }

    private func betterOf(_ a: EntitlementState, _ b: EntitlementState) -> EntitlementState {
        switch (a.expirationDate, b.expirationDate) {
        case (nil, _): return a   // lifetime wins
        case (_, nil): return b
        case (let x?, let y?): return x >= y ? a : b
        }
    }

    deinit {
        updatesTask?.cancel()
    }
}
