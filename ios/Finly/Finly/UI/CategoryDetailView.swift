import SwiftUI

struct CategoryDetailView: View {
    @EnvironmentObject private var store: TransactionStore
    @Environment(\.dismiss) private var dismiss
    let category: String
    let month: Date
    private var items: [Transaction] {
        FinanceSummary(transactions: store.transactions, month: month).transactions
            .filter { !$0.isIncome && $0.category == category }.sorted { $0.date > $1.date }
    }
    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        Label(category, systemImage: FinanceFormat.icon(category)).font(.headline).foregroundStyle(AppColors.category(category))
                        Text(FinanceFormat.money(items.reduce(0) { $0 + $1.magnitude })).font(.largeTitle.bold()).monospacedDigit()
                        Text("\(FinanceFormat.month(month)) · \(items.count) операций").font(.caption).foregroundStyle(.secondary)
                    }.padding(.vertical, 12)
                }
                if items.isEmpty {
                    FinlyEmptyState(icon: "tray", title: "Расходов пока нет", message: "В этой категории за выбранный месяц нет операций.")
                }
                ForEach(items) { item in
                    NavigationLink { TransactionDetail(transaction: item) } label: { TransactionRow(transaction: item) }
                }
            }.scrollContentBackground(.hidden).background(FinlyAmbientBackground())
                .navigationTitle("Категория").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Готово") { dismiss() } } }
        }
    }
}
