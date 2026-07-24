import Foundation

/// Builds savings copy from real numbers, and refuses to build it when the
/// numbers do not support the claim.
///
/// ## The failure this prevents
///
/// Advertising "save 20% on the web" when the web price is only 15% cheaper
/// once tax is applied is a **guideline 5.1.1 violation** (misleading
/// metadata / misrepresentation) and will hold up the build. It is an easy
/// mistake to make honestly: marketing writes the copy against the list price,
/// engineering ships it, and the actual checkout adds sales tax.
///
/// The fix is structural. Never let a percentage be a string literal. Give the
/// validator both all-in prices and let it write the sentence.
public enum PriceClaimValidator {

    public enum ValidationFailure: Error, Hashable, Sendable, CustomStringConvertible {
        /// External price is the same or higher. There is no saving to claim.
        case noSavings(inApp: Decimal, external: Decimal)
        /// Saving exists but rounds below the floor — claiming "save 1%" is
        /// technically true and reads as a trick.
        case savingsBelowThreshold(actual: Decimal, threshold: Decimal)
        /// Prices are in different currencies. Comparing them is meaningless.
        case currencyMismatch
        /// A price was zero or negative.
        case invalidPrice
        /// Destination is not https. Apple requires the link open a real web
        /// destination in the default browser; http will also trip ATS.
        case insecureDestination

        public var description: String {
            switch self {
            case .noSavings(let inApp, let external):
                return "External price (\(external)) is not lower than in-app price (\(inApp)). Do not claim a saving."
            case .savingsBelowThreshold(let actual, let threshold):
                return "Saving of \(actual) is below the display threshold of \(threshold)."
            case .currencyMismatch:
                return "In-app and external prices must be in the same currency."
            case .invalidPrice:
                return "Prices must be greater than zero."
            case .insecureDestination:
                return "External purchase destination must use https."
            }
        }
    }

    /// Minimum saving worth advertising. Below this, show the link without a
    /// percentage claim.
    public static let defaultThreshold: Decimal = 0.05

    /// Computes a claim, or explains why one cannot honestly be made.
    ///
    /// Rounds **down** to the nearest whole percent. "Save 14%" when the real
    /// figure is 14.7% is conservative and safe; rounding up is the thing that
    /// gets you rejected.
    public static func claim(
        for offer: ExternalOffer,
        threshold: Decimal = defaultThreshold
    ) -> Result<PriceClaim, ValidationFailure> {

        guard offer.destination.scheme?.lowercased() == "https" else {
            return .failure(.insecureDestination)
        }

        guard offer.inAppPrice > 0, offer.externalPriceAllInclusive > 0 else {
            return .failure(.invalidPrice)
        }

        guard offer.externalPriceAllInclusive < offer.inAppPrice else {
            return .failure(.noSavings(
                inApp: offer.inAppPrice,
                external: offer.externalPriceAllInclusive
            ))
        }

        let difference = offer.inAppPrice - offer.externalPriceAllInclusive
        let fraction = difference / offer.inAppPrice

        guard fraction >= threshold else {
            return .failure(.savingsBelowThreshold(actual: fraction, threshold: threshold))
        }

        let wholePercent = floorToWholePercent(fraction)

        return .success(PriceClaim(
            displayText: "Save \(wholePercent)% on our website",
            savingsFraction: fraction,
            inAppPrice: offer.inAppPrice,
            externalPrice: offer.externalPriceAllInclusive,
            currencyCode: offer.currencyCode
        ))
    }

    /// Copy for the case where a link is permitted but no saving is claimable.
    /// Still useful — many users prefer managing a subscription on the web.
    public static func neutralLinkText(for offer: ExternalOffer) -> String {
        "Other ways to subscribe"
    }

    static func floorToWholePercent(_ fraction: Decimal) -> Int {
        let percent = fraction * 100
        var rounded = Decimal()
        var input = percent
        NSDecimalRound(&rounded, &input, 0, .down)
        return NSDecimalNumber(decimal: rounded).intValue
    }
}
