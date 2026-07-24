#if canImport(SwiftUI)
import SwiftUI

/// "You're about to leave the app" disclosure.
///
/// Shows both prices side by side rather than only the saving, so the user can
/// verify the claim themselves. A claim the user can check is a claim a
/// reviewer can check, which is the position you want to be in.
public struct ExternalPurchaseDisclosureSheet: View {
    private let offer: ExternalOffer
    private let claim: PriceClaim?
    private let onContinue: () -> Void
    private let onCancel: () -> Void

    public init(
        offer: ExternalOffer,
        claim: PriceClaim?,
        onContinue: @escaping () -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.offer = offer
        self.claim = claim
        self.onContinue = onContinue
        self.onCancel = onCancel
    }

    public var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 20) {
                Text("You're about to go to an external website")
                    .font(.title3.weight(.semibold))

                Text("This purchase will be handled by \(hostName), not by Apple. Your App Store purchase history, subscription management, refunds, and Family Sharing will not apply.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                if let claim {
                    priceComparison(claim)
                }

                Spacer()

                VStack(spacing: 10) {
                    Button(action: onContinue) {
                        Text("Continue to \(hostName)")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)

                    Button(action: onCancel) {
                        Text("Stay in the app")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
                .controlSize(.large)
            }
            .padding(20)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .presentationDetents([.medium])
        }
    }

    private func priceComparison(_ claim: PriceClaim) -> some View {
        HStack(spacing: 0) {
            column(
                title: "In this app",
                price: claim.inAppPrice,
                currency: claim.currencyCode,
                emphasized: false
            )
            Divider().frame(height: 56)
            column(
                title: "On the website",
                price: claim.externalPrice,
                currency: claim.currencyCode,
                emphasized: true
            )
        }
        .padding(.vertical, 12)
        .background(.quaternary.opacity(0.4), in: RoundedRectangle(cornerRadius: 12))
    }

    private func column(title: String, price: Decimal, currency: String, emphasized: Bool) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(format(price, currency: currency))
                .font(.headline)
                .foregroundStyle(emphasized ? Color.primary : Color.secondary)
            Text(offer.periodDescription)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var hostName: String {
        offer.destination.host() ?? "our website"
    }

    private func format(_ value: Decimal, currency: String) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currency
        return formatter.string(from: value as NSDecimalNumber) ?? "\(value)"
    }
}
#endif
