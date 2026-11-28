import SwiftUI
import LedgerCore

/// Sets the monthly budget. A change applies from the current month on, so the
/// history keeps the budget each past month had.
struct BudgetSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var amountText = ""
    @State private var saveFailed = false
    @FocusState private var amountFocused: Bool

    private let store = BudgetStore()
    private let currentMonth = YearMonth(date: Date())

    private var currentBudget: Decimal? { store.schedule.amount(for: currentMonth) }
    private var parsedAmount: Decimal? { Money.parse(userInput: amountText) }

    private var canSave: Bool {
        guard let parsedAmount else { return false }
        return parsedAmount != currentBudget
    }

    var body: some View {
        Form {
            Section {
                HStack {
                    Text("RM").foregroundStyle(.secondary)
                    // Cents-first entry, same as the Add sheet: 1-6-0-0-0-0 reads 1600.00.
                    TextField("0.00", text: $amountText)
                        .keyboardType(.numberPad)
                        .font(.title2)
                        .monospacedDigit()
                        .focused($amountFocused)
                        .onChange(of: amountText) { _, newValue in
                            let digits = String(CentsAmount.digits(in: newValue).prefix(12))
                            let formatted = CentsAmount.display(fromDigits: digits)
                            if formatted != newValue { amountText = formatted }
                        }
                }
            } header: {
                Text("Monthly budget")
            } footer: {
                Text(footerText)
            }
            if saveFailed {
                Text("Enter an amount above zero.")
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Monthly budget")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save", action: save)
                    .disabled(!canSave)
                    .fontWeight(.semibold)
            }
        }
        .onAppear {
            if let currentBudget { amountText = Money.csvString(currentBudget) }
            amountFocused = true
        }
    }

    private var footerText: String {
        "Applies from \(currentMonth.displayName()) onwards; earlier months keep the budget they had. "
            + "Purchases marked Savings don't count toward it, and unspent budget doesn't carry over."
    }

    private func save() {
        guard let parsedAmount, store.setBudget(parsedAmount, from: currentMonth) else {
            saveFailed = true
            return
        }
        dismiss()
    }
}

#Preview {
    NavigationStack { BudgetSettingsView() }
}
