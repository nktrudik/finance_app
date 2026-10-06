import XCTest
#if SWIFT_PACKAGE
@testable import FinlyCore
#else
@testable import Finly
#endif

final class FinanceTests: XCTestCase {
    private func date(_ string: String) -> Date {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.locale = Locale(identifier: "en_US_POSIX")
        return f.date(from: string)!
    }
    private func transaction(_ amount: Decimal, category: String = "Кафе", day: String = "2026-10-05") -> Transaction {
        Transaction(date: date(day), description: "Кофе", category: category, amount: amount)
    }

    func testSummaryUsesDecimalAndSelectedMonth() {
        let values = [transaction(100, category: "Зарплата"), transaction(Decimal(string: "-0.10")!),
                      transaction(Decimal(string: "-0.20")!), transaction(-50, day: "2026-09-05")]
        let summary = FinanceSummary(transactions: values, month: date("2026-10-01"))
        XCTAssertEqual(summary.income, 100)
        XCTAssertEqual(summary.expenses, Decimal(string: "0.30"))
        XCTAssertEqual(summary.difference, Decimal(string: "99.70"))
        XCTAssertEqual(summary.categories.first?.amount, Decimal(string: "0.30"))
    }
    func testCommaCSVQuotedCommaEscapedQuoteAndMultiline() {
        let result = CSVParser.parse("date,description,amount\n2026-10-05,\"Кафе, \"\"уют\"\"\",\"-450,50\"\n2026-10-06,\"Обед\nв кафе\",-300")
        XCTAssertTrue(result.canImport, "\(result.errors)")
        XCTAssertEqual(result.transactions.count, 2)
        XCTAssertEqual(result.transactions[0].description, "Кафе, \"уют\"")
        XCTAssertEqual(result.transactions[0].amount, Decimal(string: "-450.50"))
        XCTAssertEqual(result.transactions[0].category, "Другое")
        XCTAssertEqual(result.transactions[1].description, "Обед\nв кафе")
    }
    func testSemicolonCSVWithBOMCRLFAndRussianDate() {
        let result = CSVParser.parse("\u{FEFF}date;description;amount;category\r\n05.10.2026;Кофе;-350,25;Кафе\r\n2026-10-06;Зарплата;10000;Зарплата\r\n")
        XCTAssertTrue(result.canImport)
        XCTAssertEqual(result.transactions.count, 2)
        XCTAssertEqual(result.transactions[0].amount, Decimal(string: "-350.25"))
    }
    func testInvalidRowsBlockEntireImport() {
        let result = CSVParser.parse("date,description,amount\n2026-10-05,Кофе,-100\n2026-02-30,Обед,-200\n2026-10-05,,3\n2026-10-05,Кофе,12abc\n2026-10-05,Кофе,0")
        XCTAssertEqual(result.transactions.count, 1)
        XCTAssertEqual(result.errors.count, 4)
        XCTAssertFalse(result.canImport)
    }
    func testMalformedCSVAndMissingHeadersAreRejected() {
        XCTAssertFalse(CSVParser.parse("date,description,amount\n2026-10-05,\"Кофе,-100").canImport)
        XCTAssertFalse(CSVParser.parse("description,amount\nКофе,-100").canImport)
        XCTAssertFalse(CSVParser.parse("date,date,description,amount").canImport)
        XCTAssertFalse(CSVParser.parse("").canImport)
        XCTAssertFalse(CSVParser.parse("date,description,amount\n2026-10-05,Кофе,-100,Кафе").canImport)
        XCTAssertFalse(CSVParser.parse("date,description,amount\n2026-10-05,\"Кофе\"oops,-100").canImport)
    }
    func testMoneyInputDoesNotAcceptPartialNumbers() {
        XCTAssertNil(FinanceFormat.decimal("12abc"))
        XCTAssertNil(FinanceFormat.decimal("NaN"))
        XCTAssertNil(FinanceFormat.decimal("0.001"))
        XCTAssertEqual(FinanceFormat.decimal("1 500,25"), Decimal(string: "1500.25"))
    }
    func testRepositoryRoundTripPreservesIDsAndDecimalAndEmptyArray() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let repository = JSONTransactionRepository(url: directory.appendingPathComponent("data.json"))
        XCTAssertNil(try repository.load())
        let values = [transaction(Decimal(string: "-350.25")!)]
        try repository.save(values)
        XCTAssertEqual(try repository.load(), values)
        try repository.save([])
        XCTAssertEqual(try repository.load(), [])
    }
    func testAssistantUsesNewDataAndExplainsIncompleteComparison() {
        let service = DemoAssistantService(), month = date("2026-10-01")
        let first = service.reply(to: "Сколько я потратил?", transactions: [transaction(-100)], month: month)
        let second = service.reply(to: "Сколько я потратил?", transactions: [transaction(-100), transaction(-200)], month: month)
        XCTAssertTrue(first.contains("100")); XCTAssertTrue(second.contains("300"))
        let categories = service.reply(to: "Крупнейшие категории", transactions: [transaction(-500)], month: month)
        XCTAssertTrue(categories.contains("Кафе")); XCTAssertTrue(categories.contains("500"))
        let comparison = service.reply(to: "Сравни с прошлым месяцем", transactions: [transaction(-100), transaction(-200, day: "2026-09-05")], month: month)
        XCTAssertTrue(comparison.contains("снизились")); XCTAssertTrue(comparison.contains("неполным"))
        XCTAssertTrue(service.reply(to: "Какие акции купить?", transactions: [], month: month).contains("демо-помощник"))
    }
    func testDemoHasThreeMonthsAndNoFutureOperations() {
        let now = date("2026-10-06"), values = DemoTransactions.make(now: now)
        XCTAssertTrue(values.allSatisfy { $0.date <= now })
        XCTAssertEqual(Set(values.map { Calendar.current.component(.month, from: $0.date) }), [8, 9, 10])
    }

    @MainActor func testStoreSeedsOnlyOnceAndPersistsAddDeleteResetAndImport() async {
        let repository = MemoryRepository()
        let store = TransactionStore(repository: repository, now: date("2026-10-06"))
        let initial = store.transactions
        XCTAssertEqual(TransactionStore(repository: repository).transactions, initial)
        let new = transaction(-123)
        XCTAssertTrue(store.add(new))
        XCTAssertEqual(TransactionStore(repository: repository).transactions.last, new)
        let result = store.importTransactions([new, new, transaction(-456)])
        XCTAssertEqual(result?.added, 1); XCTAssertEqual(result?.skipped, 2)
        XCTAssertTrue(store.delete(new.id)); XCTAssertFalse(store.transactions.contains(new))
        XCTAssertTrue(store.resetDemo(now: date("2026-10-06")))
        XCTAssertEqual(store.transactions.count, initial.count)
    }
    @MainActor func testStoreDoesNotChangeStateOnSaveFailure() async {
        let repository = MemoryRepository(); repository.values = []
        let store = TransactionStore(repository: repository)
        repository.failSave = true
        XCTAssertFalse(store.add(transaction(-10)))
        XCTAssertTrue(store.transactions.isEmpty)
        XCTAssertNotNil(store.errorMessage)
    }
    @MainActor func testCorruptDataIsNotOverwrittenAndCanBeRecovered() async {
        let repository = MemoryRepository(); repository.failLoad = true
        let store = TransactionStore(repository: repository)
        XCTAssertFalse(store.add(transaction(-10)))
        XCTAssertEqual(repository.saveCount, 0)
        XCTAssertTrue(store.resetDemo(now: date("2026-10-06")))
        XCTAssertEqual(repository.saveCount, 1)
    }
    @MainActor func testDeletingEverythingDoesNotReseed() async {
        let repository = MemoryRepository(); repository.values = [transaction(-100)]
        let store = TransactionStore(repository: repository)
        XCTAssertTrue(store.delete(store.transactions[0].id))
        XCTAssertTrue(TransactionStore(repository: repository).transactions.isEmpty)
    }
    func testSubscriptionPricesAndAnnualSavings() {
        XCTAssertEqual(FinlyPlan.free.price(for: .monthly), 0)
        XCTAssertEqual(FinlyPlan.free.price(for: .yearly), 0)
        XCTAssertEqual(FinlyPlan.plus.price(for: .monthly), 299)
        XCTAssertEqual(FinlyPlan.plus.price(for: .yearly), 2490)
        XCTAssertEqual(FinlyPlan.pro.price(for: .monthly), 599)
        XCTAssertEqual(FinlyPlan.pro.price(for: .yearly), 4990)
        for plan in [FinlyPlan.plus, .pro] {
            XCTAssertLessThan(plan.price(for: .yearly), plan.price(for: .monthly) * 12)
            XCTAssertEqual(plan.annualSavingsPercent, 31)
        }
    }
    @MainActor func testMembershipPersistsPlanAndBillingAndFreeHasNoPaidPeriod() async {
        let name = "FinlyMembershipTests-\(UUID())", defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        let store = SubscriptionStore(defaults: defaults)
        XCTAssertEqual(store.membership, DemoMembership())
        store.select(.pro, period: .yearly)
        XCTAssertEqual(SubscriptionStore(defaults: defaults).membership, DemoMembership(plan: .pro, period: .yearly))
        store.select(.plus, period: .monthly)
        XCTAssertEqual(SubscriptionStore(defaults: defaults).membership, DemoMembership(plan: .plus, period: .monthly))
        store.select(.free, period: .yearly)
        XCTAssertEqual(SubscriptionStore(defaults: defaults).membership, DemoMembership())
        defaults.set(Data("broken".utf8), forKey: "finly.demo.membership")
        XCTAssertEqual(SubscriptionStore(defaults: defaults).membership, DemoMembership())
    }
    @MainActor func testSessionInvalidLoginOnboardingRelaunchAndLogout() async {
        let name = "FinlyTests-\(UUID())", defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        let session = DemoSession(defaults: defaults)
        XCTAssertEqual(session.state, .auth)
        XCTAssertFalse(session.login(username: "demo", password: "wrong"))
        XCTAssertEqual(session.state, .auth)
        XCTAssertTrue(session.login(username: "demo", password: "finly2026"))
        XCTAssertEqual(session.state, .onboarding)
        XCTAssertEqual(DemoSession(defaults: defaults).state, .onboarding)
        session.finishOnboarding()
        XCTAssertEqual(DemoSession(defaults: defaults).state, .main)
        session.logout()
        XCTAssertEqual(DemoSession(defaults: defaults).state, .auth)
        XCTAssertTrue(session.login(username: "demo", password: "finly2026"))
        XCTAssertEqual(session.state, .main)
    }
}

private final class MemoryRepository: TransactionRepository {
    var values: [Transaction]?
    var failSave = false
    var failLoad = false
    var saveCount = 0
    func load() throws -> [Transaction]? {
        if failLoad { throw CocoaError(.fileReadCorruptFile) }
        return values
    }
    func save(_ transactions: [Transaction]) throws {
        if failSave { throw CocoaError(.fileWriteNoPermission) }
        saveCount += 1; values = transactions
    }
}
