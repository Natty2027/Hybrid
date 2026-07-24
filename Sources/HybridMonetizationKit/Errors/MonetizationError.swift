import Foundation

public enum MonetizationError: Error, Hashable, Sendable {
    case productsUnavailable
    case purchaseFailed(String)
    case purchasePending
    case restoreFailed(String)
    case externalSyncFailed(String)
    case verificationFailed
    case storefrontUnavailable
    case cancelled

    public var userMessage: String {
        switch self {
        case .productsUnavailable:
            return "Subscription options couldn't be loaded."
        case .purchaseFailed:
            return "That purchase didn't go through."
        case .purchasePending:
            return "Your purchase is pending approval."
        case .restoreFailed:
            return "We couldn't check your previous purchases."
        case .externalSyncFailed:
            return "We couldn't reach your account just now."
        case .verificationFailed:
            return "That purchase couldn't be verified."
        case .storefrontUnavailable:
            return "The App Store isn't reachable right now."
        case .cancelled:
            return ""
        }
    }

    public var recoverySuggestion: String {
        switch self {
        case .productsUnavailable, .storefrontUnavailable:
            return "Check your connection and try again."
        case .purchaseFailed:
            return "No charge was made. Try again."
        case .purchasePending:
            return "You'll get access as soon as it's approved. Ask a Family Sharing organizer if approval is required."
        case .restoreFailed:
            return "Try again, or contact support with your Apple Account email."
        case .externalSyncFailed:
            return "Your App Store purchases still work. Pull to refresh to try again."
        case .verificationFailed:
            return "Contact support if you believe this is a mistake."
        case .cancelled:
            return ""
        }
    }
}

extension MonetizationError: LocalizedError {
    public var errorDescription: String? { userMessage }
}
