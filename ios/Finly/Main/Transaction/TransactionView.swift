import SwiftUI

struct TransactionView: View {
    @EnvironmentObject private var store: TransactionStore
    @State private var search = ""
    @State private var kind = 0
    @State private var category = "Все категории"
    @State private var scopeMonth: Date?
    @State private var showAdd = false
    @State private var showImport = false
    @State private var deletedTransaction: Transaction?
    private var filtersActive: Bool { !search.isEmpty || kind != 0 || category != "Все категории" || scopeMonth != nil }
    private var filtered: [Transaction] {
        store.transactions.filter {
            (search.isEmpty || $0.description.localizedCaseInsensitiveContains(search)) &&
            (kind == 0 || (kind == 1 ? !$0.isIncome : $0.isIncome)) &&
            (category == "Все категории" || $0.category == category) &&
            (scopeMonth == nil || Calendar.current.isDate($0.date, equalTo: scopeMonth!, toGranularity: .month))
        }.sorted { $0.date > $1.date }
    }
    private var groups: [(date: Date, items: [Transaction])] {
        Dictionary(grouping: filtered) { Calendar.current.startOfDay(for: $0.date) }
            .map { (date: $0.key, items: $0.value) }.sorted { $0.date > $1.date }
    }
    private var categories: [String] { Array(Set(store.transactions.map(\.category))).sorted() }
    private var income: Decimal { filtered.filter(\.isIncome).reduce(0) { $0 + $1.amount } }
    private var expenses: Decimal { filtered.filter { !$0.isIncome }.reduce(0) { $0 + $1.magnitude } }

    var body: some View {
        List {
            Section {
                HStack(alignment: .top, spacing: 24) {
                    statistic("Доходы", value: income, color: AppColors.income)
                    Spacer(minLength: 0)
                    statistic("Расходы", value: expenses, color: AppColors.blue)
                }.padding(.vertical, 10)
                Picker("Тип операции", selection: $kind) {
                    Text("Все").tag(0); Text("Расходы").tag(1); Text("Доходы").tag(2)
                }.pickerStyle(.segmented)
                HStack(spacing: 12) {
                    Menu {
                        Button("Все категории") { category = "Все категории" }
                        ForEach(categories, id: \.self) { value in Button(value) { category = value } }
                    } label: {
                        Label(category == "Все категории" ? "Категории" : category, systemImage: "line.3.horizontal.decrease")
                            .font(.caption.weight(.medium)).lineLimit(1)
                    }.frame(minHeight: 44)
                    Spacer(minLength: 0)
                    Menu {
                        Button("Все периоды") { scopeMonth = nil }
                        ForEach(store.months, id: \.self) { date in Button(FinanceFormat.month(date)) { scopeMonth = date } }
                    } label: {
                        Label(scopeMonth.map(FinanceFormat.month) ?? "Все периоды", systemImage: "calendar")
                            .font(.caption.weight(.medium)).lineLimit(1)
                    }.frame(minHeight: 44)
                }
            } footer: {
                HStack {
                    Text("Операций: \(filtered.count)")
                    Spacer()
                    if filtersActive { Button("Сбросить", action: clearFilters).font(.caption.weight(.semibold)) }
                }.padding(.top, 4)
            }
            if groups.isEmpty {
                FinlyEmptyState(icon: filtersActive ? "magnifyingglass" : "tray", title: filtersActive ? "Совпадений пока нет" : "Начнём твою историю",
                    message: filtersActive ? "Попробуй другой запрос или сбрось фильтры." : "Запиши первую операцию или импортируй CSV.",
                    actionTitle: filtersActive ? "Сбросить фильтры" : "Добавить операцию", action: {
                        if filtersActive { clearFilters() } else { showAdd = true }
                    }).listRowBackground(Color.clear)
            }
            ForEach(groups, id: \.date) { group in
                Section {
                    ForEach(group.items) { transaction in
                        NavigationLink { TransactionDetail(transaction: transaction) } label: { TransactionRow(transaction: transaction) }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button("Удалить", role: .destructive) {
                                    if store.delete(transaction.id) { deletedTransaction = transaction }
                                }
                            }
                    }
                } header: { Text(group.date.formatted(.dateTime.day().month(.wide).year())) }
            }
        }.listStyle(.insetGrouped).listSectionSpacing(.custom(16)).scrollContentBackground(.hidden).background(FinlyAmbientBackground())
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Магазин или описание")
            .navigationTitle("Операции").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button { showImport = true } label: { Image(systemName: "square.and.arrow.down") }.accessibilityLabel("Импортировать CSV")
                    Button { showAdd = true } label: { Image(systemName: "plus") }
                        .accessibilityLabel("Добавить операцию").accessibilityIdentifier("addTransaction")
                }
            }
            .safeAreaInset(edge: .bottom) {
                if let deletedTransaction {
                    HStack {
                        Label("Операция удалена", systemImage: "checkmark.circle").font(.subheadline)
                        Spacer()
                        Button("Вернуть") { if store.add(deletedTransaction) { self.deletedTransaction = nil } }.font(.subheadline.weight(.semibold)).frame(minHeight: 44)
                    }.padding(18).finlyGlass(radius: 24).padding(.horizontal, 16).padding(.bottom, 8)
                }
            }
            .task(id: deletedTransaction?.id) {
                guard deletedTransaction != nil else { return }
                do { try await Task.sleep(for: .seconds(6)); deletedTransaction = nil } catch { }
            }
            .sheet(isPresented: $showAdd) { AddTransactionView() }
            .sheet(isPresented: $showImport) { CSVUploadGate(onSuccess: {}) }
            .sensoryFeedback(.selection, trigger: kind)
            .onChange(of: categories) { _, values in
                if category != "Все категории" && !values.contains(category) { category = "Все категории" }
            }
    }
    private func statistic(_ title: String, value: Decimal, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(FinanceFormat.money(value)).font(.title3.bold()).fontDesign(.rounded).foregroundStyle(color).monospacedDigit().minimumScaleFactor(0.65).lineLimit(1)
        }
    }
    private func clearFilters() { search = ""; kind = 0; category = "Все категории"; scopeMonth = nil }
}

struct TransactionDetail: View {
    @EnvironmentObject private var store: TransactionStore
    @Environment(\.dismiss) private var dismiss
    let transaction: Transaction
    @State private var confirmDelete = false

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                Image(systemName: FinanceFormat.icon(transaction.category)).font(.system(size: 34))
                    .foregroundStyle(AppColors.category(transaction.category)).padding(26)
                    .background(AppColors.blue.opacity(0.08), in: RoundedRectangle(cornerRadius: 28))
                Text(transaction.description).font(.title2.bold()).multilineTextAlignment(.center)
                Text((transaction.isIncome ? "+" : "−") + FinanceFormat.money(transaction.magnitude))
                    .font(.largeTitle.bold()).foregroundStyle(transaction.isIncome ? AppColors.income : .primary)
                FinlyCard {
                    VStack(spacing: 18) {
                        LabeledContent("Тип", value: transaction.isIncome ? "Доход" : "Расход")
                        LabeledContent("Категория", value: transaction.category)
                        LabeledContent("Дата", value: transaction.date.formatted(.dateTime.day().month(.wide).year()))
                    }.font(.subheadline)
                }
                Button("Удалить операцию", role: .destructive) { confirmDelete = true }.padding()
            }.padding(24).frame(maxWidth: 600).frame(maxWidth: .infinity)
        }.background(FinlyAmbientBackground()).navigationTitle("Операция").navigationBarTitleDisplayMode(.inline)
            .confirmationDialog("Удалить эту операцию?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Удалить", role: .destructive) { if store.delete(transaction.id) { dismiss() } }
            }
    }
}

struct AddTransactionView: View {
    @EnvironmentObject private var store: TransactionStore
    @Environment(\.dismiss) private var dismiss
    @State private var isIncome = false
    @State private var amount = ""
    @State private var description = ""
    @State private var category = "Продукты"
    @State private var date = Date()
    @State private var errorText: String?
    @FocusState private var focusedField: Int?
    private var isValid: Bool { (FinanceFormat.decimal(amount) ?? 0) > 0 && !description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Тип", selection: $isIncome) { Text("Расход").tag(false); Text("Доход").tag(true) }.pickerStyle(.segmented)
                    VStack(alignment: .leading, spacing: 12) {
                        Text(isIncome ? "Сколько пришло?" : "Сколько потрачено?").font(.caption).foregroundStyle(.secondary)
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            TextField("0", text: $amount).keyboardType(.decimalPad).font(.system(.largeTitle, design: .rounded, weight: .bold))
                                .focused($focusedField, equals: 0).accessibilityIdentifier("transactionAmount")
                            Text("₽").font(.title2).foregroundStyle(.secondary)
                        }
                    }.padding(.vertical, 18)
                } footer: { Text("Введи положительную сумму, до двух знаков после запятой.") }
                Section("Детали") {
                    TextField("Например, кофе по дороге", text: $description).focused($focusedField, equals: 1)
                        .submitLabel(.done).onSubmit { focusedField = nil }.accessibilityIdentifier("transactionDescription")
                    Picker(selection: $category) {
                        ForEach(FinanceFormat.categories, id: \.self) { Text($0).tag($0) }
                    } label: { Label("Категория", systemImage: FinanceFormat.icon(category)).foregroundStyle(AppColors.category(category)) }
                    DatePicker(selection: $date, displayedComponents: .date) { Label("Дата", systemImage: "calendar") }
                }
                if let errorText { Section { Label(errorText, systemImage: "exclamationmark.circle").font(.footnote).foregroundStyle(.red) } }
            }.scrollDismissesKeyboard(.interactively).scrollContentBackground(.hidden).background(FinlyAmbientBackground())
                .navigationTitle("Новая операция").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() } }
                    ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Готово") { focusedField = nil } }
                }
                .safeAreaInset(edge: .bottom) {
                    PrimaryButton(title: isIncome ? "Добавить доход" : "Добавить расход", icon: "checkmark", action: save)
                        .disabled(!isValid).opacity(isValid ? 1 : 0.5).accessibilityIdentifier("saveTransaction")
                        .padding(16).background(.regularMaterial)
                }
                .onChange(of: isIncome) { _, value in category = value ? "Зарплата" : "Продукты" }
                .sensoryFeedback(.selection, trigger: isIncome)
        }
    }
    private func save() {
        let title = description.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let value = FinanceFormat.decimal(amount), value > 0, !title.isEmpty else {
            errorText = "Укажи описание и сумму больше нуля, до двух знаков после запятой."; return
        }
        focusedField = nil
        if store.add(Transaction(date: Calendar.current.startOfDay(for: date), description: title,
            category: category, amount: isIncome ? value : -value)) { dismiss() }
        else { errorText = store.errorMessage }
    }
}
