import Foundation

/// Pure, testable rules about where external purchase links are permitted.
///
/// Split out from `StorefrontGate` so the policy can be unit tested without
/// StoreKit, and so that when the permitted set changes — and it will, as
/// regulators in other jurisdictions land — you edit one list.
public enum StorefrontPolicy {

    /// Storefronts where the app may show buttons, external links, or other
    /// calls to action directing customers to purchase mechanisms outside IAP,
    /// with no entitlement required.
    ///
    /// Currently the US only, following the May 2025 guideline revision.
    ///
    /// **Do not add to this list speculatively.** The EU has its own regime
    /// under the DMA with different mechanics (alternative distribution,
    /// separate entitlements, different fee structure) — an EU link is not the
    /// same product as a US link and must not be treated as one here.
    public static let externalPurchaseLinkStorefronts: Set<String> = ["USA", "US"]

    public static func permitsExternalPurchaseLinks(countryCode: String) -> Bool {
        externalPurchaseLinkStorefronts.contains(countryCode.uppercased())
    }

    /// StoreKit returns ISO 3166-1 alpha-3 ("USA"). Some other Apple APIs and
    /// most web tooling return alpha-2 ("US"). Normalizing both is cheaper than
    /// debugging why the link never appears on a device that is clearly in the
    /// US.
    public static func normalize(_ countryCode: String) -> String {
        countryCode.uppercased()
    }
}
