import Foundation

/// Remotely-configurable paywall description.
///
/// Prices, headline copy, and which plan is highlighted should come from your
/// server, not from a string literal in a build you shipped three weeks ago.
/// If you use RevenueCat's dashboard paywalls, this type is what you decode
/// their config into so the rest of the kit stays vendor-neutral; if you don't,
/// serve the same JSON from your own endpoint.
///
/// Everything here is `Decodable` with tolerant defaults, because a paywall
/// that fails to decode is a paywall that shows nothing, and a paywall that
/// shows nothing is zero revenue plus a "app is incomplete" rejection.
public struct PaywallConfiguration: Codable, Hashable, Sendable {

    public struct Plan: Codable, Hashable, Sendable, Identifiable {
        public let id: String
        /// StoreKit product identifier.
        public let productID: String
        public let title: String
        public let subtitle: String?
        /// Badge copy, e.g. "Best value". Optional; do not invent urgency.
        public let badge: String?
        public let isHighlighted: Bool

        public init(
            id: String,
            productID: String,
            title: String,
            subtitle: String? = nil,
            badge: String? = nil,
            isHighlighted: Bool = false
        ) {
            self.id = id
            self.productID = productID
            self.title = title
            self.subtitle = subtitle
            self.badge = badge
            self.isHighlighted = isHighlighted
        }
    }

    public let headline: String
    public let subheadline: String?
    public let benefits: [String]
    public let plans: [Plan]
    /// Shown under the buttons. Apple requires subscription terms be visible
    /// before purchase: length, price, auto-renewal, and links to your terms
    /// and privacy policy. Missing these is a routine rejection.
    public let termsText: String
    public let termsURL: URL
    public let privacyURL: URL
    /// Whether to offer the external web option where the storefront allows it.
    public let offersExternalPurchase: Bool

    public init(
        headline: String,
        subheadline: String? = nil,
        benefits: [String] = [],
        plans: [Plan],
        termsText: String,
        termsURL: URL,
        privacyURL: URL,
        offersExternalPurchase: Bool = false
    ) {
        self.headline = headline
        self.subheadline = subheadline
        self.benefits = benefits
        self.plans = plans
        self.termsText = termsText
        self.termsURL = termsURL
        self.privacyURL = privacyURL
        self.offersExternalPurchase = offersExternalPurchase
    }

    /// Bundled fallback. Ship one. If your config endpoint is down at launch,
    /// this is what stands between you and an empty paywall.
    public static func fallback(
        productID: String,
        termsURL: URL,
        privacyURL: URL
    ) -> PaywallConfiguration {
        PaywallConfiguration(
            headline: "Unlock everything",
            subheadline: nil,
            benefits: [],
            plans: [Plan(id: "default", productID: productID, title: "Subscribe", isHighlighted: true)],
            termsText: "Subscription renews automatically until cancelled. Cancel any time in Settings.",
            termsURL: termsURL,
            privacyURL: privacyURL,
            offersExternalPurchase: false
        )
    }
}
