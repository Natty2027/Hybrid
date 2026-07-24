#if canImport(SwiftUI)
import SwiftUI

/// A complete, drop-in paywall assembled from the kit's pieces.
///
/// The kit ships the hard parts — storefront gating, the price-claim validator,
/// the disclosure sheet, restore with every outcome named — but leaving them as
/// loose parts means every adopter re-assembles the same screen and re-makes the
/// same layout mistakes. `PaywallView` is the assembled screen: headline and
/// benefits from a `PaywallConfiguration`, one button per plan, the required
/// subscription terms, a `RestorePurchasesButton`, and — only where the
/// storefront permits it — the `ExternalPurchaseLink`.
///
/// It stays vendor-neutral by not touching StoreKit purchasing itself. You pass
/// `onPurchase`, which receives the tapped `Plan`; run your own
/// `Product.purchase()` there. The view owns presentation, ordering, and the
/// compliance-sensitive bits (IAP stays visually primary, the external link
/// subordinate); you own the transaction.
public struct PaywallView: View {

    private let configuration: PaywallConfiguration
    private let externalOffer: ExternalOffer?
    private let restoreCoordinator: RestoreCoordinator
    private let onPurchase: (PaywallConfiguration.Plan) -> Void

    @Environment(\.openURL) private var openURL

    /// - Parameters:
    ///   - configuration: headline, benefits, plans, and terms. Serve this from
    ///     your backend with a bundled `.fallback(...)` for when it is
    ///     unreachable.
    ///   - restoreCoordinator: drives the "Restore purchases" button.
    ///   - externalOffer: the web offer to surface where the storefront allows
    ///     it. Pass `nil` to never show an external link. Ignored entirely when
    ///     `configuration.offersExternalPurchase` is `false`.
    ///   - onPurchase: called with the plan the user tapped. Perform the
    ///     StoreKit purchase here.
    public init(
        configuration: PaywallConfiguration,
        restoreCoordinator: RestoreCoordinator,
        externalOffer: ExternalOffer? = nil,
        onPurchase: @escaping (PaywallConfiguration.Plan) -> Void
    ) {
        self.configuration = configuration
        self.restoreCoordinator = restoreCoordinator
        self.externalOffer = externalOffer
        self.onPurchase = onPurchase
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                header
                if !configuration.benefits.isEmpty {
                    benefits
                }
                plans
                externalPurchase
                terms
                RestorePurchasesButton(coordinator: restoreCoordinator)
                    .frame(maxWidth: .infinity)
            }
            .padding(24)
        }
    }

    // MARK: - Sections

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(configuration.headline)
                .font(.largeTitle.weight(.bold))
            if let subheadline = configuration.subheadline {
                Text(subheadline)
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var benefits: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(configuration.benefits, id: \.self) { benefit in
                Label(benefit, systemImage: "checkmark.circle.fill")
                    .font(.body)
                    .labelStyle(.titleAndIcon)
                    .foregroundStyle(.primary)
            }
        }
    }

    private var plans: some View {
        VStack(spacing: 12) {
            ForEach(configuration.plans) { plan in
                planButton(plan)
            }
        }
    }

    @ViewBuilder
    private func planButton(_ plan: PaywallConfiguration.Plan) -> some View {
        Button {
            onPurchase(plan)
        } label: {
            VStack(spacing: 4) {
                HStack {
                    Text(plan.title)
                        .font(.headline)
                    if let badge = plan.badge {
                        Text(badge)
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(.tint, in: Capsule())
                            .foregroundStyle(.white)
                    }
                }
                if let subtitle = plan.subtitle {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
        }
        // IAP is always the primary call to action. The external link, below,
        // is deliberately lighter weight — see ExternalPurchaseLink and
        // Docs/REGION_GATING.md on the look-alike-button rejection trap.
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
    }

    @ViewBuilder
    private var externalPurchase: some View {
        if configuration.offersExternalPurchase, let externalOffer {
            let claim: PriceClaim? = {
                if case .success(let value) = PriceClaimValidator.claim(for: externalOffer) {
                    return value
                }
                return nil
            }()
            // Renders to nothing outside permitted storefronts; the gate is read
            // from the environment installed via `.hybridStorefrontGate(_:)`.
            ExternalPurchaseLink(offer: externalOffer, claim: claim)
        }
    }

    private var terms: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(configuration.termsText)
                .font(.footnote)
                .foregroundStyle(.secondary)
            HStack(spacing: 16) {
                Button("Terms") { openURL(configuration.termsURL) }
                Button("Privacy") { openURL(configuration.privacyURL) }
            }
            .font(.footnote)
            .buttonStyle(.plain)
            .foregroundStyle(.tint)
        }
    }
}

// MARK: - Preview

#if DEBUG
#Preview("US storefront — with web offer") {
    let store = EntitlementStore(productMapping: { _ in nil })
    let gate = StorefrontGate()
    gate.override(status: .known(countryCode: "USA"))

    return PaywallView(
        configuration: PaywallConfiguration(
            headline: "Unlock Pro",
            subheadline: "Everything, everywhere.",
            benefits: ["Unlimited projects", "Offline mode", "Priority support"],
            plans: [
                .init(id: "m", productID: "com.example.pro.monthly", title: "Monthly", subtitle: "$9.99 / month"),
                .init(id: "y", productID: "com.example.pro.yearly", title: "Yearly", subtitle: "$79.99 / year", badge: "Best value", isHighlighted: true)
            ],
            termsText: "Subscription renews automatically until cancelled. Cancel any time in Settings.",
            termsURL: URL(string: "https://example.com/terms")!,
            privacyURL: URL(string: "https://example.com/privacy")!,
            offersExternalPurchase: true
        ),
        restoreCoordinator: RestoreCoordinator(entitlementStore: store),
        externalOffer: ExternalOffer(
            inAppPrice: 9.99,
            externalPriceAllInclusive: 8.49,
            currencyCode: "USD",
            destination: URL(string: "https://example.com/subscribe")!,
            periodDescription: "per month"
        ),
        onPurchase: { _ in }
    )
    .hybridStorefrontGate(gate)
}
#endif
#endif
