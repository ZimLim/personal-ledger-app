import SwiftUI
import LedgerCore

/// Slide-over history drawer (RFC §FR-3): months grouped by year, newest first,
/// each showing its monthly-budget spending (savings purchases excluded) and,
/// for a month over its budget, the overrun in red. Only months with transactions are listed, plus the
/// current month (always). Selecting a month switches the ledger. Settings is
/// reached from the foot of the drawer.
struct LedgerSidebarView: View {
    let transactions: [Transaction]
    let selectedMonth: YearMonth
    let budgetSchedule: BudgetSchedule
    let onSelect: (YearMonth) -> Void
    let onOpenSettings: () -> Void

    private var currentMonth: YearMonth { YearMonth(date: Date()) }

    private var months: [LedgerMonth] {
        var list = LedgerGrouping.byMonth(transactions.map(\.data))
        if !list.contains(where: { $0.month == currentMonth }) {
            list.append(LedgerMonth(month: currentMonth, transactions: []))
            list.sort { $0.month > $1.month }
        }
        return list
    }

    private var byYear: [(year: Int, months: [LedgerMonth])] {
        Dictionary(grouping: months, by: { $0.month.year })
            .map { (year: $0.key, months: $0.value.sorted { $0.month > $1.month }) }
            .sorted { $0.year > $1.year }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Ledgers")
                .font(.title2)
                .fontWeight(.bold)
                .padding()
            List {
                ForEach(byYear, id: \.year) { group in
                    Section(String(group.year)) {
                        ForEach(group.months, id: \.month) { ledgerMonth in
                            monthRow(ledgerMonth)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            Divider()
            Button(action: onOpenSettings) {
                Label("Settings", systemImage: "gearshape")
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color(.systemBackground))
    }

    private func monthRow(_ ledgerMonth: LedgerMonth) -> some View {
        Button {
            onSelect(ledgerMonth.month)
        } label: {
            HStack {
                Text(ledgerMonth.month.monthName())
                if ledgerMonth.month == currentMonth {
                    Text("(current)").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                monthTotals(summary(for: ledgerMonth))
            }
            .fontWeight(ledgerMonth.month == selectedMonth ? .semibold : .regular)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func summary(for ledgerMonth: LedgerMonth) -> BudgetSummary {
        BudgetSummary(
            transactions: ledgerMonth.transactions,
            budget: budgetSchedule.amount(for: ledgerMonth.month)
        )
    }

    /// Monthly-budget spending, matching the ledger header's headline, with the
    /// overrun in red under it for a month that went over budget.
    private func monthTotals(_ summary: BudgetSummary) -> some View {
        VStack(alignment: .trailing, spacing: 1) {
            Text(MoneyFormatter.displayEffective(summary.budgetSpent))
                .font(.caption)
                .foregroundStyle(.secondary)
            if let overrun = summary.overrun {
                Text("\(MoneyFormatter.display(overrun)) over")
                    .font(.caption2)
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.overBudget)
            }
        }
        .monospacedDigit()
    }
}
