import XCTest
@testable import HybridMonetizationKit

final class PriceClaimValidatorTests: XCTestCase {

    private func offer(inApp: Decimal, external: Decimal, scheme: String = "https") -> ExternalOffer {
        ExternalOffer(
            inAppPrice: inApp,
            externalPriceAllInclusive: external,
            currencyCode: "USD",
            destination: URL(string: "\(scheme)://example.com/subscribe")!,
            periodDescription: "per month"
        )
    }

    func testComputesHonestSaving() throws {
        let result = PriceClaimValidator.claim(for: offer(inApp: 10, external: 8))
        guard case .success(let claim) = result else {
            return XCTFail("Expected a valid claim")
        }
        XCTAssertEqual(claim.displayText, "Save 20% on our website")
    }

    func testRoundsDownRatherThanUp() throws {
        let result = PriceClaimValidator.claim(for: offer(inApp: 10, external: 8.53))
        guard case .success(let claim) = result else {
            return XCTFail("Expected a valid claim")
        }
        XCTAssertEqual(claim.displayText, "Save 14% on our website",
                       "Must round down; rounding up overstates the saving")
    }

    func testRejectsWhenExternalIsMoreExpensive() {
        let result = PriceClaimValidator.claim(for: offer(inApp: 8, external: 10))
        guard case .failure(let failure) = result else {
            return XCTFail("Expected failure")
        }
        guard case .noSavings = failure else {
            return XCTFail("Expected .noSavings, got \(failure)")
        }
    }

    func testRejectsWhenPricesAreEqual() {
        let result = PriceClaimValidator.claim(for: offer(inApp: 10, external: 10))
        guard case .failure(.noSavings) = result else {
            return XCTFail("Equal prices are not a saving")
        }
    }

    func testRejectsTrivialSavings() {
        let result = PriceClaimValidator.claim(for: offer(inApp: 10, external: 9.90))
        guard case .failure(.savingsBelowThreshold) = result else {
            return XCTFail("Expected threshold rejection")
        }
    }

    func testRejectsInsecureDestination() {
        let result = PriceClaimValidator.claim(for: offer(inApp: 10, external: 8, scheme: "http"))
        guard case .failure(.insecureDestination) = result else {
            return XCTFail("http destinations must be rejected")
        }
    }

    func testRejectsZeroPrice() {
        let result = PriceClaimValidator.claim(for: offer(inApp: 0, external: 0))
        guard case .failure(.invalidPrice) = result else {
            return XCTFail("Expected .invalidPrice")
        }
    }

    func testFloorHelper() {
        XCTAssertEqual(PriceClaimValidator.floorToWholePercent(0.147), 14)
        XCTAssertEqual(PriceClaimValidator.floorToWholePercent(0.20), 20)
        XCTAssertEqual(PriceClaimValidator.floorToWholePercent(0.999), 99)
    }

    func testNeutralCopyAvailableWhenNoClaim() {
        let text = PriceClaimValidator.neutralLinkText(for: offer(inApp: 10, external: 10))
        XCTAssertFalse(text.isEmpty)
        XCTAssertFalse(text.contains("%"), "Neutral copy must not imply a saving")
    }
}
