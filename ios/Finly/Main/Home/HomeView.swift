import SwiftUI
import Charts

struct HomeView: View {
    @EnvironmentObject private var store: TransactionStore
    @EnvironmentObject private var subscription: SubscriptionStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .largeTitle) private var amountSize = 46.0
    @Binding var month: Date
    let onAIRequested: () -> Void
    @State private var showAdd = false
    @State private var showImport = false
    @State private var showSubscription = false
    @State private var selectedDay: Date?
    @State private var selectedCategory: CategoryTotal?
    private var summary: FinanceSummary { FinanceSummary(transactions: store.transactions, month: month) }
    private var recent: [Transaction] { Array(summary.transactions.sorted { $0.date > $1.date }.prefix(4)) }
    private var dailyExpenses: [(date: Date, amount: Double)] {
        let grouped = Dictionary(grouping: summary.transactions.filter { !$0.isIncome }) { Calendar.current.startOfDay(for: $0.date) }
        let start = Calendar.current.dateInterval(of: .month, for: month)!.start
        return (Calendar.current.range(of: .day, in: .month, for: month) ?? 1..<29).map { day in
            let date = Calendar.current.date(byAdding: .day, value: day - 1, to: start)!
            let amount = grouped[date, default: []].reduce(Decimal.zero) { $0 + $1.magnitude }
            return (date, NSDecimalNumber(decimal: amount).doubleValue)
        }
    }
    private var chartTicks: [Date] {
        dailyExpenses.enumerated().compactMap { $0.offset.isMultiple(of: 7) ? $0.element.date : nil }
    }
    private var selectedExpense: (date: Date, amount: Double)? {
        guard let selectedDay else { return nil }
        return dailyExpenses.first { Calendar.current.isDate($0.date, inSameDayAs: selectedDay) }
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                header
                hero
                quickActions
                expenseChart
                insight
                categoriesCard
                recentCard
            }.padding(.horizontal, 20).padding(.top, 12).padding(.bottom, 28).frame(maxWidth: 700).frame(maxWidth: .infinity)
        }.background(FinlyAmbientBackground()).navigationTitle("Finly").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSubscription = true } label: {
                        Label(subscription.membership.plan.title, systemImage: subscription.membership.plan.icon)
                            .font(.caption.weight(.medium)).foregroundStyle(AppColors.blue)
                    }.accessibilityLabel("Тариф Finly \(subscription.membership.plan.title)")
                }
            }
            .sheet(isPresented: $showAdd) { AddTransactionView() }
            .sheet(isPresented: $showImport) { CSVUploadGate(onSuccess: {}) }
            .sheet(isPresented: $showSubscription) { SubscriptionView() }
            .sheet(item: $selectedCategory) { CategoryDetailView(category: $0.category, month: month) }
            .onChange(of: month) { _, _ in selectedDay = nil }
            .sensoryFeedback(.selection, trigger: month)
    }
    private var header: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Привет, Кирилл").font(.subheadline).foregroundStyle(.secondary)
                Spacer(minLength: 8)
                MonthPicker(month: $month)
            }
            Text("Твой месяц").font(.largeTitle.bold()).fontDesign(.rounded)
        }
    }
    private var hero: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 9) {
                Text("РАЗНИЦА ДОХОДОВ И РАСХОДОВ").font(.caption2.weight(.semibold)).tracking(1.2).foregroundStyle(.white.opacity(0.7))
                Text(FinanceFormat.money(summary.difference))
                    .font(.system(size: amountSize, weight: .bold, design: .rounded)).monospacedDigit().minimumScaleFactor(0.45).lineLimit(1)
                    .contentTransition(.numericText())
                Text("По операциям за месяц, не баланс счёта").font(.caption).foregroundStyle(.white.opacity(0.85))
            }
            Divider().overlay(.white.opacity(0.15))
            HStack(alignment: .top, spacing: 20) {
                heroMetric("Доходы", amount: summary.income, icon: "arrow.down.left")
                Spacer(minLength: 0)
                heroMetric("Расходы", amount: summary.expenses, icon: "arrow.up.right")
            }
        }.padding(24).foregroundStyle(.white).frame(maxWidth: .infinity, alignment: .leading)
            .background(FinlyHeroSurface(color: AppColors.gradientTop))
            .shadow(color: AppColors.gradientMiddle.opacity(0.18), radius: 20, y: 9)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: month)
    }
    private func heroMetric(_ title: String, amount: Decimal, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Label(title, systemImage: icon).font(.caption).foregroundStyle(.white.opacity(0.75))
            Text(FinanceFormat.money(amount)).font(.title3.weight(.semibold)).monospacedDigit().minimumScaleFactor(0.6).lineLimit(1)
        }
    }
    private var quickActions: some View {
        HStack(spacing: 10) {
            quickAction("Добавить", icon: "plus", action: { showAdd = true })
            quickAction("Импорт", icon: "square.and.arrow.down", action: { showImport = true })
            quickAction("Спросить", icon: "sparkles", action: onAIRequested).accessibilityIdentifier("openAssistant")
        }
    }
    private func quickAction(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 9) {
                Image(systemName: icon).font(.system(size: 20, weight: .medium)).foregroundStyle(AppColors.blue)
                Text(title).font(.caption.weight(.semibold)).foregroundStyle(.primary)
            }.padding(.vertical, 17).frame(maxWidth: .infinity).background(AppColors.card, in: RoundedRectangle(cornerRadius: 21))
        }.buttonStyle(FinlyPressStyle())
    }
    private var expenseChart: some View {
        VStack(alignment: .leading, spacing: 15) {
            FinlySectionHeader(title: "Ритм расходов", subtitle: "Коснись графика, чтобы увидеть сумму за день")
            FinlyCard {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(selectedExpense?.date.formatted(.dateTime.day().month(.wide)) ?? "Всего за месяц").font(.caption).foregroundStyle(.secondary)
                            Text(selectedExpense.map { FinanceFormat.money(Decimal($0.amount)) } ?? FinanceFormat.money(summary.expenses))
                                .font(.title2.bold()).fontDesign(.rounded).monospacedDigit().contentTransition(.numericText())
                        }
                        Spacer()
                        Text("₽").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                    }
                    if summary.expenses == 0 {
                        FinlyEmptyState(icon: "chart.bar", title: "История начинается здесь", message: "Добавь первый расход, и график оживёт.", actionTitle: "Добавить расход", action: { showAdd = true })
                    } else {
                        Chart(dailyExpenses, id: \.date) { item in
                            BarMark(x: .value("День", item.date, unit: .day), y: .value("Расходы, ₽", item.amount))
                                .foregroundStyle(selectedDay == nil || Calendar.current.isDate(item.date, inSameDayAs: selectedDay!) ? AppColors.blue : AppColors.blue.opacity(0.22)).cornerRadius(4)
                            if let selectedExpense, Calendar.current.isDate(item.date, inSameDayAs: selectedExpense.date) {
                                RuleMark(x: .value("Выбранный день", selectedExpense.date, unit: .day))
                                    .foregroundStyle(AppColors.blue.opacity(0.3)).lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 4]))
                            }
                        }.frame(height: 155).chartXSelection(value: $selectedDay)
                            .chartXAxis { AxisMarks(values: chartTicks) { _ in AxisValueLabel(format: .dateTime.day()) } }
                            .chartYAxis { AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { _ in AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3])); AxisValueLabel() } }
                    }
                }
            }
        }
    }
    private var insight: some View {
        Button(action: onAIRequested) {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: "sparkles").font(.subheadline).foregroundStyle(AppColors.blue)
                    .frame(width: 38, height: 38).background(AppColors.blue.opacity(0.08), in: RoundedRectangle(cornerRadius: 13))
                VStack(alignment: .leading, spacing: 6) {
                    Text("Finly заметил").font(.caption.weight(.semibold)).foregroundStyle(AppColors.blue)
                    if let top = summary.categories.first {
                        Text("Больше всего — \(top.category.lowercased())").font(.subheadline.weight(.semibold)).foregroundStyle(.primary)
                        Text("\(FinanceFormat.money(top.amount)) из \(FinanceFormat.money(summary.expenses)) расходов. Обсудим твой месяц?")
                            .font(.caption).foregroundStyle(.secondary).lineSpacing(3)
                    } else {
                        Text("Начнём с первого шага").font(.subheadline.weight(.semibold)).foregroundStyle(.primary)
                        Text("Добавь операции — я помогу увидеть главное.").font(.caption).foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "arrow.up.right").font(.caption).foregroundStyle(AppColors.blue)
            }.padding(18).background(AppColors.blue.opacity(0.045), in: RoundedRectangle(cornerRadius: 22))
                .overlay(RoundedRectangle(cornerRadius: 22).stroke(AppColors.blue.opacity(0.09)))
        }.buttonStyle(FinlyPressStyle())
    }
    private var categoriesCard: some View {
        VStack(alignment: .leading, spacing: 15) {
            FinlySectionHeader(title: "Структура расходов", subtitle: "Выбери категорию, чтобы открыть её операции")
            FinlyCard {
                VStack(spacing: 20) {
                    if summary.categories.isEmpty {
                        FinlyEmptyState(icon: "chart.pie", title: "Всё впереди", message: "Здесь появится распределение твоих расходов.")
                    } else {
                        Chart(summary.categories) { item in
                            SectorMark(angle: .value("Расходы", NSDecimalNumber(decimal: item.amount).doubleValue), innerRadius: .ratio(0.8), angularInset: 3)
                                .foregroundStyle(AppColors.category(item.category)).cornerRadius(5)
                                .accessibilityLabel(item.category).accessibilityValue(FinanceFormat.money(item.amount))
                        }.frame(height: 160).chartLegend(.hidden)
                            .chartBackground { _ in
                                VStack(spacing: 5) {
                                    Text("\(summary.categories.count)").font(.largeTitle.weight(.semibold)).fontDesign(.rounded)
                                    Text("категорий").font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        ForEach(summary.categories) { category in
                            Button { selectedCategory = category } label: {
                                HStack(spacing: 12) {
                                    RoundedRectangle(cornerRadius: 3).fill(AppColors.category(category.category)).frame(width: 7, height: 28)
                                    Text(category.category).font(.subheadline).foregroundStyle(.primary)
                                    Spacer(minLength: 4)
                                    VStack(alignment: .trailing, spacing: 3) {
                                        Text(FinanceFormat.money(category.amount)).font(.subheadline.weight(.semibold)).foregroundStyle(.primary).monospacedDigit()
                                        Text("\(Int((NSDecimalNumber(decimal: category.amount).doubleValue / NSDecimalNumber(decimal: summary.expenses).doubleValue * 100).rounded()))% расходов").font(.caption2).foregroundStyle(.secondary)
                                    }
                                    Image(systemName: "chevron.right").font(.caption2).foregroundStyle(.tertiary)
                                }.padding(.vertical, 4).frame(minHeight: 44).contentShape(Rectangle())
                            }.buttonStyle(FinlyPressStyle())
                        }
                    }
                }
            }
        }
    }
    private var recentCard: some View {
        VStack(alignment: .leading, spacing: 15) {
            FinlySectionHeader(title: "Последние операции", subtitle: FinanceFormat.month(month))
            FinlyCard {
                VStack(spacing: 14) {
                    if recent.isEmpty {
                        FinlyEmptyState(icon: "tray", title: "Здесь пока тихо", message: "Добавь операцию вручную или импортируй CSV.", actionTitle: "Добавить операцию", action: { showAdd = true })
                    }
                    ForEach(recent) { transaction in
                        NavigationLink { TransactionDetail(transaction: transaction) } label: { TransactionRow(transaction: transaction) }
                        if transaction.id != recent.last?.id { Divider() }
                    }
                }
            }
        }
    }
}
