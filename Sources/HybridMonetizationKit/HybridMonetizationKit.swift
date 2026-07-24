import Foundation

/// # HybridMonetizationKit
///
/// StoreKit 2 entitlements plus a compliant US external web checkout, in one
/// binary, region-gated at runtime.
///
/// ## The situation
///
/// After the May 2025 court order in Epic v. Apple and Apple's failed appeal,
/// Apple revised guidelines 3.1.1, 3.1.1(a), 3.1.3 and 3.1.3(a) so that apps on
/// the **US storefront** may include buttons, external links, and other calls
/// to action pointing to purchase mechanisms outside in-app purchase — no
/// entitlement required. The 27% commission on external purchases was struck
/// down. Outside the US, the previous restrictions still apply.
///
/// That is real margin, and it is genuinely awkward to implement. The reported
/// failure modes are consistent: misleading comparative pricing (5.1.1),
/// missing disclosure on buttons that visually resemble the IAP button, and
/// global builds shipping external-link UI with no region check — which fail
/// review outside the US and can cost you the entitlement. Implementation
/// guides advise budgeting two rejection rounds.
///
/// This kit removes those three by construction:
///
/// - `StorefrontGate` reads `Storefront.current` (not locale, not IP) and
///   `ExternalPurchaseLink` renders `EmptyView()` anywhere it is not permitted.
///   Fails closed on unknown.
/// - `PriceClaimValidator` computes the savings percentage from two all-in
///   prices and rounds down. You cannot hardcode "save 20%".
/// - `ExternalPurchaseDisclosureSheet` ships the leaving-the-app disclosure
///   with both prices shown, and defaults to on.
///
/// And the parts every subscription app needs regardless:
///
/// - `EntitlementStore` merges StoreKit and externally-purchased entitlements,
///   so a user who bought on the web and reinstalled is not locked out.
/// - `RestoreCoordinator` names `.noPurchasesFound` as its own case, because
///   that is the state a reviewer hits and a silent success reads as broken.
///
/// ## Setup
///
/// ```swift
/// @main
/// struct MyApp: App {
///     @State private var storefront = StorefrontGate()
///     @State private var entitlements = EntitlementStore(
///         productMapping: { productID in
///             productID.hasPrefix("com.you.pro") ? .pro : nil
///         },
///         externalSync: { try await api.fetchWebEntitlements() }
///     )
///
///     var body: some Scene {
///         WindowGroup {
///             RootView()
///                 .hybridStorefrontGate(storefront)
///                 .environment(entitlements)
///                 .task {
///                     storefront.start()
///                     entitlements.start()
///                 }
///         }
///     }
/// }
/// ```
///
/// ## Adding the link
///
/// ```swift
/// let offer = ExternalOffer(
///     inAppPrice: 9.99,
///     externalPriceAllInclusive: 8.49,   // AFTER tax. Not the list price.
///     currencyCode: "USD",
///     destination: URL(string: "https://yourdomain.com/subscribe")!,
///     periodDescription: "per month"
/// )
///
/// switch PriceClaimValidator.claim(for: offer) {
/// case .success(let claim):
///     ExternalPurchaseLink(offer: offer, claim: claim)
/// case .failure:
///     // No honest saving to claim — still link, just without the percentage.
///     ExternalPurchaseLink(offer: offer, claim: nil)
/// }
/// ```
///
/// See `Docs/REGION_GATING.md`, `Docs/TEST_MATRIX.md`, and
/// `Docs/APP_REVIEW_NOTES.md` before submitting.
public enum HybridMonetizationKit {
    public static let version = "1.0.0"
}
