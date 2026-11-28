import SwiftUI
import LedgerCore

/// Pinned header: the viewed month, what has been spent from the monthly budget
/// (refunds subtract, so it can be negative), how much of the budget is left,
/// and a separate running total of purchases paid from savings (RFC §FR-1).
struct RunningTotalHeader: View {
    let month: YearMonth
    let summary: BudgetSummary
    /// False under a payment-method filter: a filtered total measured against
    /// the whole budget would show a misleading "left".
    let showsBudget: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(month.displayName())
                .font(.title3)
                .fontWeight(.semibold)
            Text(MoneyFormatter.displayEffective(summary.budgetSpent))
                .font(.largeTitle)
                .fontWeight(.bold)
                .monospacedDigit()
                .contentTransition(.numericText())
            if showsBudget, let budgetLine {
                budgetLine
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            if summary.savingsSpent != 0 {
                Text("\(MoneyFormatter.displayEffective(summary.savingsSpent)) from savings")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal)
        .padding(.vertical, 12)
        .background(Color(.systemBackground))
    }

    /// e.g. "of RM 1,600.00 · RM 419.60 left", or "of RM 1,600.00 · RM 50.00 over"
    /// with the overrun in red.
    private var budgetLine: Text? {
        guard let budget = summary.budget, let remaining = summary.remaining else { return nil }
        let of = "of \(MoneyFormatter.display(budget)) · "
        guard let overrun = summary.overrun else {
            return Text(verbatim: of + "\(MoneyFormatter.display(remaining)) left")
        }
        let over = Text(verbatim: "\(MoneyFormatter.display(overrun)) over")
            .fontWeight(.semibold)
            .foregroundStyle(Color.overBudget)
        return Text("\(of)\(over)")
    }
}
