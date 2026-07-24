import Foundation
import StoreKit

/// Determines whether external-purchase UI may be shown.
///
/// ## Why this type exists
///
/// After the May 2025 court order in Epic v. Apple and Apple's failed appeal,
/// Apple updated guidelines 3.1.1, 3.1.1(a), 3.1.3 and 3.1.3(a) so that apps on
/// the **United States storefront** may include buttons, external links, and
/// other calls to action pointing to purchase mechanisms outside in-app
/// purchase — without needing the StoreKit External Purchase Link Entitlement.
///
/// That permission is storefront-scoped. Outside the US, the old restrictions
/// still apply. Shipping a single global build whose external-link UI renders
/// everywhere is a documented way to fail review in non-US regions, and in some
/// reports to have the entitlement revoked outright.
///
/// So: **the link is a runtime decision, not a build-time one.** Ship one
/// binary, read the storefront at runtime, render accordingly.
///
/// ## The subtlety people miss
///
/// `Storefront.current` is the App Store storefront the account is signed in
/// to. It is **not** the device locale, not the SIM country, and not the IP
/// address. A user in Berlin signed into a US Apple Account is on the US
/// storefront. Using `Locale.current.region` here is wrong and will both show
/// the link to people who should not see it and hide it from people who should.
///
/// The storefront can also change while the app is running — the user switches
/// accounts in Settings. `Storefront.updates` is why this is an observable
/// object rather than a one-shot function.
@MainActor
@Observable
public final class StorefrontGate {

    public enum Status: Equatable {
        /// Storefront not yet determined. Render neither IAP-only nor hybrid UI
        /// yet; show a skeleton. Do not default to "show the link".
        case undetermined
        case known(countryCode: String)
        /// StoreKit could not tell us. Fail closed — treat as non-US.
        case unavailable
    }

    public private(set) var status: Status = .undetermined

    /// The only question the rest of the app should ask.
    ///
    /// Fails closed: `undetermined` and `unavailable` both return false.
    /// Showing an external link where it is not permitted is a review failure;
    /// not showing it where it is permitted costs you some margin. The
    /// asymmetry decides the default.
    public var allowsExternalPurchaseLinks: Bool {
        guard case .known(let code) = status else { return false }
        return StorefrontPolicy.permitsExternalPurchaseLinks(countryCode: code)
    }

    public var countryCode: String? {
        guard case .known(let code) = status else { return nil }
        return code
    }

    @ObservationIgnored
    private nonisolated(unsafe) var observationTask: Task<Void, Never>?

    public init() {}

    /// Call once at app launch, then leave it running.
    public func start() {
        Task { await refresh() }

        observationTask = Task { [weak self] in
            for await storefront in Storefront.updates {
                guard let self else { return }
                await MainActor.run {
                    self.status = .known(countryCode: storefront.countryCode.uppercased())
                }
            }
        }
    }

    public func refresh() async {
        if let storefront = await Storefront.current {
            status = .known(countryCode: storefront.countryCode.uppercased())
        } else {
            status = .unavailable
        }
    }

    /// Test seam.
    public func override(status newStatus: Status) {
        status = newStatus
    }

    deinit {
        observationTask?.cancel()
    }
}
