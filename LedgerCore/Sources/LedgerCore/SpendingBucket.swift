import Foundation

/// Which pot of money a transaction is paid from. `monthly` purchases count
/// against the monthly budget; `savings` purchases (one-off treats like a family
/// birthday dinner) are tallied separately and never eat into it.
///
/// Stored on a transaction as a raw `String` (like `category`) so more buckets
/// can be added later as an additive change, with no data migration.
public enum SpendingBucket: String, CaseIterable, Sendable {
    case monthly
    case savings

    /// Every new entry, manual or Apple Pay, starts in the monthly budget.
    public static let `default`: SpendingBucket = .monthly

    public var displayName: String {
        switch self {
        case .monthly: return "Monthly budget"
        case .savings: return "Savings"
        }
    }

    /// Maps a stored string back to a known case. Anything unrecognised counts
    /// toward the monthly budget, so an unknown value can never hide spending.
    public static func from(stored raw: String) -> SpendingBucket {
        SpendingBucket(rawValue: raw) ?? .default
    }
}
