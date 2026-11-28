import Foundation

/// A month's spending split by bucket, measured against its budget.
///
/// Savings spending is a plain running total: it has no limit and never changes
/// what is left of the budget. Unspent budget does not roll over.
public struct BudgetSummary: Equatable, Sendable {
    /// Effective total of `monthly`-bucket transactions (refunds subtract).
    public let budgetSpent: Decimal
    /// Effective total of `savings`-bucket transactions (refunds subtract).
    public let savingsSpent: Decimal
    /// The month's budget, or `nil` when none has been set.
    public let budget: Decimal?

    public init(transactions: [TransactionData], budget: Decimal?) {
        let savings = transactions.filter { SpendingBucket.from(stored: $0.bucket) == .savings }
        let monthly = transactions.filter { SpendingBucket.from(stored: $0.bucket) == .monthly }
        self.budgetSpent = LedgerTotals.total(of: monthly)
        self.savingsSpent = LedgerTotals.total(of: savings)
        self.budget = budget
    }

    /// Budget minus monthly spending. Negative when over budget; `nil` with no budget.
    public var remaining: Decimal? {
        budget.map { $0 - budgetSpent }
    }

    /// How far spending is past the budget, as a positive amount; `nil` when
    /// within budget or with no budget.
    public var overrun: Decimal? {
        guard let remaining, remaining < 0 else { return nil }
        return -remaining
    }
}
