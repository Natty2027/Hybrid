import Foundation

/// A level of access the user has unlocked.
///
/// Deliberately decoupled from product identifiers. Code should ask
/// "does the user have `.pro`" — never "did they buy
/// `com.you.app.pro.monthly.v2`". When you add an annual plan, a promo tier,
/// or migrate SKUs, the entitlement stays the same and nothing downstream
/// changes.
public struct Entitlement: Hashable, Sendable, Codable, Identifiable, ExpressibleByStringLiteral {
    public let id: String

    public init(_ id: String) { self.id = id }
    public init(stringLiteral value: String) { self.id = value }

    public static let pro: Entitlement = "pro"
    public static let unlimited: Entitlement = "unlimited"
}

/// How the user obtained access. Matters more than it looks.
public enum EntitlementSource: String, Hashable, Sendable, Codable {
    /// Bought through StoreKit.
    case appStore
    /// Bought on your website and synced down through your backend.
    case external
    /// Granted by you — support credit, beta tester, comp.
    case granted
}

public struct EntitlementState: Hashable, Sendable, Codable {
    public let entitlement: Entitlement
    public let source: EntitlementSource
    public let expirationDate: Date?
    /// True when the subscription is in a billing retry or grace period. The
    /// user should keep access and see a soft prompt to fix payment — not be
    /// locked out. Cutting access during grace period generates support
    /// tickets and one-star reviews.
    public let isInGracePeriod: Bool
    /// True when the user has cancelled but the paid period has not ended.
    public let willRenew: Bool

    public init(
        entitlement: Entitlement,
        source: EntitlementSource,
        expirationDate: Date? = nil,
        isInGracePeriod: Bool = false,
        willRenew: Bool = true
    ) {
        self.entitlement = entitlement
        self.source = source
        self.expirationDate = expirationDate
        self.isInGracePeriod = isInGracePeriod
        self.willRenew = willRenew
    }

    public var isActive: Bool {
        guard let expirationDate else { return true }
        return expirationDate > Date() || isInGracePeriod
    }
}
