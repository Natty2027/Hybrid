import Foundation

/// A savings claim shown next to an external purchase link.
///
/// You do not construct this by hand and you cannot hardcode the percentage.
/// `PriceClaimValidator` computes it from the two real prices. That constraint
/// is the entire point of the type.
public struct PriceClaim: Hashable, Sendable {
    /// Copy safe to display, e.g. "Save 15% on our website".
    public let displayText: String
    /// The computed saving, for analytics or A/B tests.
    public let savingsFraction: Decimal
    /// Both prices, so the UI can show them side by side if it wants to.
    public let inAppPrice: Decimal
    public let externalPrice: Decimal
    public let currencyCode: String

    init(
        displayText: String,
        savingsFraction: Decimal,
        inAppPrice: Decimal,
        externalPrice: Decimal,
        currencyCode: String
    ) {
        self.displayText = displayText
        self.savingsFraction = savingsFraction
        self.inAppPrice = inAppPrice
        self.externalPrice = externalPrice
        self.currencyCode = currencyCode
    }
}

/// What you describe to the validator.
public struct ExternalOffer: Hashable, Sendable {
    /// Price the user pays in-app through StoreKit, in the storefront currency.
    public let inAppPrice: Decimal
    /// Price the user actually pays on your website, **after tax and fees**,
    /// in the same currency. Not the headline price. Not the pre-tax price.
    public let externalPriceAllInclusive: Decimal
    public let currencyCode: String
    /// Destination. Must be a domain you own or are responsible for.
    public let destination: URL
    /// Billing period label, e.g. "per month". Used to build honest copy.
    public let periodDescription: String

    public init(
        inAppPrice: Decimal,
        externalPriceAllInclusive: Decimal,
        currencyCode: String,
        destination: URL,
        periodDescription: String
    ) {
        self.inAppPrice = inAppPrice
        self.externalPriceAllInclusive = externalPriceAllInclusive
        self.currencyCode = currencyCode
        self.destination = destination
        self.periodDescription = periodDescription
    }
}
