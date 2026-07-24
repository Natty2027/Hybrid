import SwiftUI
import HybridMonetizationKit

/// A runnable demo of `HybridMonetizationKit`.
///
/// The point of this app is to make the *invisible* behaviour visible: the
/// external-purchase link is region-gated on `Storefront.current`, which you
/// cannot easily flip on a development machine. So this demo drives the gate
/// directly with a segmented control — switch between the US and a non-US
/// storefront and watch `ExternalPurchaseLink` appear and disappear from the
/// paywall. No StoreKit account required.
///
/// Everything below the toggle is the real `PaywallView` from the kit, wired to
/// a real `RestoreCoordinator` and `EntitlementStore`. The purchase button is
/// stubbed (`onPurchase`) because a real purchase needs a signed-in sandbox
/// account and a StoreKit configuration; every other path is live.
@main
struct DemoApp: App {
    var body: some Scene {
        WindowGroup {
            DemoRootView()
        }
    }
}

struct DemoRootView: View {
    // The kit's real objects.
    @State private var gate = StorefrontGate()
    @State private var entitlements = EntitlementStore(productMapping: { _ in nil })
    @State private var restore: RestoreCoordinator

    @State private var storefront: DemoStorefront = .unitedStates
    @State private var lastPurchaseAttempt: String?

    init() {
        let store = EntitlementStore(productMapping: { _ in nil })
        _entitlements = State(initialValue: store)
        _restore = State(initialValue: RestoreCoordinator(entitlementStore: store))
    }

    var body: some View {
        VStack(spacing: 0) {
            controlPanel
            Divider()
            PaywallView(
                configuration: Self.demoConfiguration,
                restoreCoordinator: restore,
                externalOffer: Self.demoOffer,
                onPurchase: { plan in
                    lastPurchaseAttempt = plan.title
                }
            )
            .hybridStorefrontGate(gate)
        }
        .onAppear { apply(storefront) }
    }

    private var controlPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Demo controls")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            Picker("Storefront", selection: $storefront) {
                ForEach(DemoStorefront.allCases) { store in
                    Text(store.label).tag(store)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: storefront) { _, newValue in apply(newValue) }

            Text(gate.allowsExternalPurchaseLinks
                 ? "External purchase link is PERMITTED on this storefront."
                 : "External purchase link is HIDDEN on this storefront.")
                .font(.footnote)
                .foregroundStyle(gate.allowsExternalPurchaseLinks ? .green : .secondary)

            if let lastPurchaseAttempt {
                Text("Last purchase tapped: \(lastPurchaseAttempt) (stubbed)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
    }

    private func apply(_ store: DemoStorefront) {
        gate.override(status: .known(countryCode: store.countryCode))
    }
}

enum DemoStorefront: String, CaseIterable, Identifiable {
    case unitedStates
    case unitedKingdom

    var id: String { rawValue }

    var label: String {
        switch self {
        case .unitedStates: return "🇺🇸 United States"
        case .unitedKingdom: return "🇬🇧 United Kingdom"
        }
    }

    var countryCode: String {
        switch self {
        case .unitedStates: return "USA"
        case .unitedKingdom: return "GBR"
        }
    }
}

extension DemoRootView {
    static let demoConfiguration = PaywallConfiguration(
        headline: "Unlock Pro",
        subheadline: "One subscription. Everything included.",
        benefits: ["Unlimited projects", "Offline mode", "Priority support"],
        plans: [
            .init(id: "m", productID: "com.example.pro.monthly", title: "Monthly", subtitle: "$9.99 / month"),
            .init(id: "y", productID: "com.example.pro.yearly", title: "Yearly", subtitle: "$79.99 / year", badge: "Best value", isHighlighted: true)
        ],
        termsText: "Subscription renews automatically until cancelled. Cancel any time in Settings.",
        termsURL: URL(string: "https://example.com/terms")!,
        privacyURL: URL(string: "https://example.com/privacy")!,
        offersExternalPurchase: true
    )

    static let demoOffer = ExternalOffer(
        inAppPrice: 9.99,
        externalPriceAllInclusive: 8.49,
        currencyCode: "USD",
        destination: URL(string: "https://example.com/subscribe")!,
        periodDescription: "per month"
    )
}
