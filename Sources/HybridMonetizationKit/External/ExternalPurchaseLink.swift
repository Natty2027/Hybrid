#if canImport(SwiftUI)
import SwiftUI

/// The external purchase link, with the guardrails attached.
///
/// Renders **nothing** unless the storefront gate says the current storefront
/// permits it. There is no way to force it on; that is deliberate.
///
/// ## Two rejection traps this handles
///
/// **Look-alike buttons.** If the external link visually resembles the in-app
/// purchase button — similar size, position, prominence — reviewers treat it
/// as one and expect the full disclosure flow. App Review pattern-matches on
/// the visual, not on your intent. `style: .secondary` is the default here for
/// that reason: keep it clearly subordinate to the StoreKit button, or accept
/// that you are in look-alike territory and keep the disclosure sheet on.
///
/// **Opening in-app.** The destination must open in the user's default
/// browser, not a `SFSafariViewController` or an embedded `WKWebView`.
/// `openURL` does the right thing; do not "improve" this by keeping the user
/// in the app.
public struct ExternalPurchaseLink: View {

    public enum Style {
        /// Plain text link. Safest.
        case subtle
        /// Bordered button, clearly lighter weight than the IAP call to action.
        case secondary
    }

    private let offer: ExternalOffer
    private let claim: PriceClaim?
    private let style: Style
    private let requiresDisclosure: Bool
    private let onOpen: (() -> Void)?

    @State private var showingDisclosure = false
    @Environment(\.openURL) private var openURL
    @Environment(\.hybridStorefrontGate) private var gate

    /// - Parameters:
    ///   - offer: the external destination and its real prices.
    ///   - claim: result of `PriceClaimValidator.claim(for:)`. Pass `nil` to
    ///     show a neutral link with no savings language.
    ///   - requiresDisclosure: show the "you're leaving the app" sheet before
    ///     opening. Default true. Turn it off only if you have made the link
    ///     unmistakably subordinate and have accepted the risk.
    public init(
        offer: ExternalOffer,
        claim: PriceClaim? = nil,
        style: Style = .secondary,
        requiresDisclosure: Bool = true,
        onOpen: (() -> Void)? = nil
    ) {
        self.offer = offer
        self.claim = claim
        self.style = style
        self.requiresDisclosure = requiresDisclosure
        self.onOpen = onOpen
    }

    public var body: some View {
        Group {
            if gate?.allowsExternalPurchaseLinks == true {
                button
            } else {
                // Renders to nothing outside permitted storefronts. Not hidden
                // with `.opacity(0)` or `.disabled` — actually absent from the
                // hierarchy, so it cannot be reached by accessibility tools or
                // by a screenshot taken in the wrong region.
                EmptyView()
            }
        }
        .sheet(isPresented: $showingDisclosure) {
            ExternalPurchaseDisclosureSheet(
                offer: offer,
                claim: claim,
                onContinue: {
                    showingDisclosure = false
                    open()
                },
                onCancel: { showingDisclosure = false }
            )
        }
    }

    @ViewBuilder
    private var button: some View {
        switch style {
        case .subtle:
            Button(action: tapped) {
                Text(labelText)
                    .font(.footnote)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.tint)

        case .secondary:
            Button(action: tapped) {
                Text(labelText)
                    .font(.subheadline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.regular)
        }
    }

    private var labelText: String {
        claim?.displayText ?? PriceClaimValidator.neutralLinkText(for: offer)
    }

    private func tapped() {
        if requiresDisclosure {
            showingDisclosure = true
        } else {
            open()
        }
    }

    private func open() {
        onOpen?()
        // Default browser. Not an in-app web view.
        openURL(offer.destination)
    }
}

// MARK: - Environment plumbing

private struct StorefrontGateKey: EnvironmentKey {
    static let defaultValue: StorefrontGate? = nil
}

public extension EnvironmentValues {
    var hybridStorefrontGate: StorefrontGate? {
        get { self[StorefrontGateKey.self] }
        set { self[StorefrontGateKey.self] = newValue }
    }
}

public extension View {
    /// Install the gate once at the root of your app.
    func hybridStorefrontGate(_ gate: StorefrontGate) -> some View {
        environment(\.hybridStorefrontGate, gate)
    }
}
#endif
