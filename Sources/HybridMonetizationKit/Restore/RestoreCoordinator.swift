import Foundation
import StoreKit

/// Restore purchases, with every outcome named.
///
/// ## Why this is not a one-liner
///
/// Apple requires a restore mechanism for non-consumable and auto-renewable
/// purchases, and reviewers test it. The rejection is rarely "there is no
/// restore button" — it is that the button appears to do nothing. A restore
/// that silently succeeds with zero purchases found is indistinguishable from
/// a broken restore, and it is the most common state a reviewer will hit,
/// because the review account has never bought anything.
///
/// So `.noPurchasesFound` is a distinct, explicitly-messaged case. It is not
/// an error and it is not a silent success.
@MainActor
@Observable
public final class RestoreCoordinator {

    public enum Outcome: Equatable {
        case idle
        case inProgress
        /// Found and restored at least one entitlement.
        case restored(count: Int)
        /// Completed successfully but there was nothing to restore.
        /// Message this clearly. Do not show a spinner and stop.
        case noPurchasesFound
        case failed(MonetizationError)
    }

    public private(set) var outcome: Outcome = .idle

    private let entitlementStore: EntitlementStore

    public init(entitlementStore: EntitlementStore) {
        self.entitlementStore = entitlementStore
    }

    public func restore() async {
        outcome = .inProgress

        do {
            // Prompts for Apple Account credentials. Required for a true
            // restore — reading currentEntitlements alone will not recover
            // purchases made on a different device or before a reinstall.
            try await AppStore.sync()

            await entitlementStore.refresh()
            let count = entitlementStore.active.count

            outcome = count > 0 ? .restored(count: count) : .noPurchasesFound

        } catch {
            if (error as NSError).code == 2 { // user cancelled the sign-in sheet
                outcome = .idle
            } else {
                outcome = .failed(.restoreFailed(error.localizedDescription))
            }
        }
    }

    public func reset() {
        outcome = .idle
    }

    /// User-facing copy for every outcome. No path returns an empty string
    /// except `.idle`, so no path can produce a silent no-op.
    public var message: String {
        switch outcome {
        case .idle:
            return ""
        case .inProgress:
            return "Checking your purchases…"
        case .restored(let count):
            return count == 1
                ? "Your purchase has been restored."
                : "\(count) purchases have been restored."
        case .noPurchasesFound:
            return "No previous purchases were found for this Apple Account. If you subscribed on our website, sign in with that account instead."
        case .failed(let error):
            return error.userMessage
        }
    }
}
