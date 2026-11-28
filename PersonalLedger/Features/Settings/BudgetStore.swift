import Foundation
import LedgerCore

/// Keeps the monthly budget schedule in `UserDefaults`. `LedgerCore.BudgetSchedule`
/// holds the rules; this type only reads and writes it. Each write replaces the
/// stored value with a new one.
struct BudgetStore {
    static let defaultsKey = "monthlyBudgetSchedule"

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// Stored preferences are untrusted: anything but a string-to-string
    /// dictionary reads as no budget, and bad entries are dropped.
    var schedule: BudgetSchedule {
        BudgetSchedule(stored: defaults.dictionary(forKey: Self.defaultsKey) as? [String: String] ?? [:])
    }

    /// Makes `amount` the budget from `month` on; earlier months keep theirs.
    /// Returns `false` and stores nothing unless `amount` is positive.
    @discardableResult
    func setBudget(_ amount: Decimal, from month: YearMonth) -> Bool {
        guard amount > 0 else { return false }
        defaults.set(schedule.setting(amount, from: month).stored, forKey: Self.defaultsKey)
        return true
    }
}
