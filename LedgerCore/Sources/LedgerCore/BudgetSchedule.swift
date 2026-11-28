import Foundation

/// One budget amount and the month it takes effect from.
public struct BudgetEntry: Equatable, Sendable {
    public let from: YearMonth
    /// Positive, rounded to 2 dp.
    public let amount: Decimal

    public init(from: YearMonth, amount: Decimal) {
        self.from = from
        self.amount = amount
    }
}

/// The monthly budget over time. Changing the budget adds an entry that applies
/// from that month on, so earlier months keep the amount they had.
///
/// Immutable: `setting(_:from:)` returns a new schedule.
public struct BudgetSchedule: Equatable, Sendable {
    /// Sorted by `from`, oldest first, at most one entry per month.
    public let entries: [BudgetEntry]

    public init(entries: [BudgetEntry] = []) {
        let latestPerMonth = Dictionary(entries.map { ($0.from, $0) }, uniquingKeysWith: { _, new in new })
        self.entries = latestPerMonth.values.sorted { $0.from < $1.from }
    }

    public var isEmpty: Bool { entries.isEmpty }

    /// The budget in force for `month`: the newest entry starting on or before
    /// it. Months before the first entry use the first entry, so setting a
    /// budget for the first time also shows it on past months. `nil` when no
    /// budget has ever been set.
    public func amount(for month: YearMonth) -> Decimal? {
        guard let first = entries.first else { return nil }
        return entries.last(where: { $0.from <= month })?.amount ?? first.amount
    }

    /// A new schedule where `amount` applies from `month` on, replacing any
    /// entry already starting in that month. Later entries are kept.
    public func setting(_ amount: Decimal, from month: YearMonth) -> BudgetSchedule {
        BudgetSchedule(entries: entries.filter { $0.from != month }
            + [BudgetEntry(from: month, amount: Money.rounded(amount))])
    }

    // MARK: Storage

    /// Plain string pairs for `UserDefaults`: `"YYYY-MM"` to a 2 dp amount.
    /// Strings, not numbers, so the amount never passes through `Double`.
    public var stored: [String: String] {
        Dictionary(uniqueKeysWithValues: entries.map {
            (String(format: "%04d-%02d", $0.from.year, $0.from.month), Money.csvString($0.amount))
        })
    }

    /// Reads stored pairs back, skipping any that are malformed or not positive.
    public init(stored: [String: String]) {
        self.init(entries: stored.compactMap { key, value in
            guard let month = Self.parseMonth(key),
                  let amount = Decimal(string: value, locale: Money.posix),
                  amount > 0
            else { return nil }
            return BudgetEntry(from: month, amount: Money.rounded(amount))
        })
    }

    private static func parseMonth(_ key: String) -> YearMonth? {
        let parts = key.split(separator: "-")
        guard parts.count == 2,
              let year = Int(parts[0]), let month = Int(parts[1]),
              (1...12).contains(month)
        else { return nil }
        return YearMonth(year: year, month: month)
    }
}
