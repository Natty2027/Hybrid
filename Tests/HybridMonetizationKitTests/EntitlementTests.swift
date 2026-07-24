import XCTest
@testable import HybridMonetizationKit

final class EntitlementStateTests: XCTestCase {

    func testLifetimeEntitlementIsAlwaysActive() {
        let state = EntitlementState(entitlement: .pro, source: .appStore, expirationDate: nil)
        XCTAssertTrue(state.isActive)
    }

    func testExpiredEntitlementIsInactive() {
        let past = Date().addingTimeInterval(-3600)
        let state = EntitlementState(entitlement: .pro, source: .appStore, expirationDate: past)
        XCTAssertFalse(state.isActive)
    }

    func testGracePeriodKeepsAccessAfterExpiry() {
        let past = Date().addingTimeInterval(-3600)
        let state = EntitlementState(
            entitlement: .pro,
            source: .appStore,
            expirationDate: past,
            isInGracePeriod: true
        )
        XCTAssertTrue(state.isActive, "Grace period must preserve access")
    }

    func testCancelledButUnexpiredStillHasAccess() {
        let future = Date().addingTimeInterval(86_400)
        let state = EntitlementState(
            entitlement: .pro,
            source: .appStore,
            expirationDate: future,
            willRenew: false
        )
        XCTAssertTrue(state.isActive, "Cancelled users keep access until the paid period ends")
    }

    func testExternalSourceIsFirstClass() {
        let state = EntitlementState(entitlement: .pro, source: .external, expirationDate: nil)
        XCTAssertTrue(state.isActive)
        XCTAssertEqual(state.source, .external)
    }

    func testEntitlementStringLiteral() {
        let custom: Entitlement = "team_seat"
        XCTAssertEqual(custom.id, "team_seat")
        XCTAssertEqual(Entitlement.pro.id, "pro")
    }
}

final class PaywallConfigurationTests: XCTestCase {

    func testFallbackIsUsable() {
        let config = PaywallConfiguration.fallback(
            productID: "com.example.pro.monthly",
            termsURL: URL(string: "https://example.com/terms")!,
            privacyURL: URL(string: "https://example.com/privacy")!
        )
        XCTAssertFalse(config.plans.isEmpty, "Fallback must never produce an empty paywall")
        XCTAssertFalse(config.termsText.isEmpty, "Subscription terms must always be present")
        XCTAssertFalse(config.offersExternalPurchase, "Fallback must not assume external purchase is permitted")
    }

    func testRoundTripsThroughJSON() throws {
        let original = PaywallConfiguration(
            headline: "Go Pro",
            subheadline: "Everything unlocked",
            benefits: ["Unlimited decks", "Offline mode"],
            plans: [
                .init(id: "m", productID: "com.example.monthly", title: "Monthly"),
                .init(id: "y", productID: "com.example.yearly", title: "Yearly", badge: "Best value", isHighlighted: true)
            ],
            termsText: "Renews automatically until cancelled.",
            termsURL: URL(string: "https://example.com/terms")!,
            privacyURL: URL(string: "https://example.com/privacy")!,
            offersExternalPurchase: true
        )

        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(PaywallConfiguration.self, from: data)
        XCTAssertEqual(decoded, original)
    }
}
