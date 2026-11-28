import SwiftUI
import LedgerCore

/// Minimal settings sheet (RFC §7 screen 5). Holds the Apple Pay auto-logging
/// entry points for now; export shortcuts join it with Phase 2.
struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var budget: Decimal?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    NavigationLink { BudgetSettingsView() } label: {
                        LabeledContent("Monthly budget", value: budget.map(MoneyFormatter.display) ?? "Not set")
                    }
                } header: {
                    Text("Budget")
                } footer: {
                    Text("Mark a purchase as Savings when you add or edit it to keep it out of the budget.")
                }
                Section {
                    NavigationLink("Set up auto-logging") { AutomationSetupView() }
                    NavigationLink("Card names") { CardMappingView() }
                } header: {
                    Text("Apple Pay")
                } footer: {
                    Text("Log Apple Pay payments into the ledger automatically, using a Shortcuts automation.")
                }
            }
            .onAppear { budget = BudgetStore().schedule.amount(for: YearMonth(date: Date())) }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

#Preview {
    SettingsView()
        .modelContainer(for: Transaction.self, inMemory: true)
}
