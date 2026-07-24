import XCTest
@testable import HybridMonetizationKit

final class StorefrontPolicyTests: XCTestCase {

    func testUSStorefrontPermitsLinks() {
        XCTAssertTrue(StorefrontPolicy.permitsExternalPurchaseLinks(countryCode: "USA"))
        XCTAssertTrue(StorefrontPolicy.permitsExternalPurchaseLinks(countryCode: "US"))
    }

    func testCaseInsensitive() {
        XCTAssertTrue(StorefrontPolicy.permitsExternalPurchaseLinks(countryCode: "usa"))
    }

    func testNonUSStorefrontsAreBlocked() {
        for code in ["GBR", "DEU", "FRA", "JPN", "CAN", "AUS", "NLD", "BRA", "IND"] {
            XCTAssertFalse(
                StorefrontPolicy.permitsExternalPurchaseLinks(countryCode: code),
                "\(code) must not show external purchase links"
            )
        }
    }

    func testEUStorefrontsAreNotTreatedAsUS() {
        XCTAssertFalse(StorefrontPolicy.permitsExternalPurchaseLinks(countryCode: "DEU"))
        XCTAssertFalse(StorefrontPolicy.permitsExternalPurchaseLinks(countryCode: "IRL"))
    }

    func testUnknownCodeIsBlocked() {
        XCTAssertFalse(StorefrontPolicy.permitsExternalPurchaseLinks(countryCode: ""))
        XCTAssertFalse(StorefrontPolicy.permitsExternalPurchaseLinks(countryCode: "ZZZ"))
    }
}

@MainActor
final class StorefrontGateTests: XCTestCase {

    func testUndeterminedFailsClosed() {
        let gate = StorefrontGate()
        gate.override(status: .undetermined)
        XCTAssertFalse(gate.allowsExternalPurchaseLinks)
    }

    func testUnavailableFailsClosed() {
        let gate = StorefrontGate()
        gate.override(status: .unavailable)
        XCTAssertFalse(gate.allowsExternalPurchaseLinks)
    }

    func testKnownUSAllows() {
        let gate = StorefrontGate()
        gate.override(status: .known(countryCode: "USA"))
        XCTAssertTrue(gate.allowsExternalPurchaseLinks)
        XCTAssertEqual(gate.countryCode, "USA")
    }

    func testKnownNonUSBlocks() {
        let gate = StorefrontGate()
        gate.override(status: .known(countryCode: "GBR"))
        XCTAssertFalse(gate.allowsExternalPurchaseLinks)
    }

    func testStorefrontChangeFlipsPermission() {
        let gate = StorefrontGate()
        gate.override(status: .known(countryCode: "USA"))
        XCTAssertTrue(gate.allowsExternalPurchaseLinks)
        gate.override(status: .known(countryCode: "JPN"))
        XCTAssertFalse(gate.allowsExternalPurchaseLinks)
    }
}
