import Foundation
import Combine

struct Transaction: Identifiable, Codable, Equatable {
    var id = UUID()
    var date: Date
    var description: String
    var category: String
    var amount: Decimal

    var isIncome: Bool { amount > 0 }
    var magnitude: Decimal { amount < 0 ? -amount : amount }
    var duplicateKey: String {
        let day = Calendar.current.startOfDay(for: date).timeIntervalSince1970
        return "\(day)|\(description)|\(amount)|\(category)"
    }
}

enum FinanceFormat {
    static func money(_ amount: Decimal) -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.numberStyle = .currency
        formatter.currencyCode = "RUB"
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = amount == Decimal(NSDecimalNumber(decimal: amount).int64Value) ? 0 : 2
        return formatter.string(from: NSDecimalNumber(decimal: amount)) ?? "\(amount) ₽"
    }

    static func decimal(_ text: String) -> Decimal? {
        let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "\u{00A0}", with: "")
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: ",", with: ".")
        guard normalized.range(of: #"^[+-]?\d+(\.\d{1,2})?$"#, options: .regularExpression) != nil,
              let value = Decimal(string: normalized, locale: Locale(identifier: "en_US_POSIX")),
              !value.isNaN else { return nil }
        return value
    }

    static func month(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateFormat = "LLLL yyyy"
        return formatter.string(from: date).capitalized
    }

    static let categories = ["Продукты", "Кафе", "Транспорт", "Дом", "Покупки", "Здоровье", "Развлечения", "Зарплата", "Другое"]
    static func icon(_ category: String) -> String {
        switch category {
        case "Продукты": return "basket.fill"
        case "Кафе": return "cup.and.saucer.fill"
        case "Транспорт": return "tram.fill"
        case "Дом": return "house.fill"
        case "Покупки": return "bag.fill"
        case "Здоровье": return "heart.fill"
        case "Развлечения": return "play.rectangle.fill"
        case "Зарплата": return "briefcase.fill"
        default: return "circle.grid.2x2.fill"
        }
    }
}

struct CategoryTotal: Identifiable {
    var category: String
    var amount: Decimal
    var id: String { category }
}

struct FinanceSummary {
    let transactions: [Transaction]
    init(transactions: [Transaction], month: Date, calendar: Calendar = .current) {
        self.transactions = transactions.filter { calendar.isDate($0.date, equalTo: month, toGranularity: .month) }
    }
    var income: Decimal { transactions.filter(\.isIncome).reduce(0) { $0 + $1.amount } }
    var expenses: Decimal { transactions.filter { !$0.isIncome }.reduce(0) { $0 + $1.magnitude } }
    var difference: Decimal { income - expenses }
    var categories: [CategoryTotal] {
        Dictionary(grouping: transactions.filter { !$0.isIncome }, by: \.category)
            .map { CategoryTotal(category: $0.key, amount: $0.value.reduce(0) { $0 + $1.magnitude }) }
            .sorted { $0.amount > $1.amount }
    }
}

protocol TransactionRepository {
    func load() throws -> [Transaction]?
    func save(_ transactions: [Transaction]) throws
}

struct JSONTransactionRepository: TransactionRepository {
    let url: URL
    init(url: URL? = nil) {
        self.url = url ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Finly/transactions.json")
    }
    func load() throws -> [Transaction]? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try JSONDecoder().decode([Transaction].self, from: Data(contentsOf: url))
    }
    func save(_ transactions: [Transaction]) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(transactions).write(to: url, options: .atomic)
    }
}

@MainActor
final class TransactionStore: ObservableObject {
    @Published private(set) var transactions: [Transaction] = []
    @Published var errorMessage: String?
    private let repository: TransactionRepository
    private var canWrite = true

    init(repository: TransactionRepository = JSONTransactionRepository(), now: Date = Date()) {
        self.repository = repository
        do {
            if let saved = try repository.load() { transactions = saved }
            else {
                let demo = DemoTransactions.make(now: now)
                try repository.save(demo)
                transactions = demo
            }
        } catch {
            canWrite = false
            errorMessage = "Не удалось открыть данные. Файл сохранён без изменений. Перезапусти приложение или восстанови демоданные в настройках."
        }
    }

    @discardableResult
    private func commit(_ values: [Transaction], recovery: Bool = false) -> Bool {
        guard canWrite || recovery else {
            errorMessage = "Сначала восстанови доступ к данным в настройках."
            return false
        }
        do {
            try repository.save(values)
            transactions = values
            canWrite = true
            return true
        } catch {
            errorMessage = "Не удалось сохранить изменения. Попробуй ещё раз."
            return false
        }
    }
    @discardableResult func add(_ transaction: Transaction) -> Bool { commit(transactions + [transaction]) }
    @discardableResult func delete(_ id: UUID) -> Bool { commit(transactions.filter { $0.id != id }) }
    @discardableResult func resetDemo(now: Date = Date()) -> Bool { commit(DemoTransactions.make(now: now), recovery: true) }
    func importTransactions(_ imported: [Transaction]) -> (added: Int, skipped: Int)? {
        var keys = Set(transactions.map(\.duplicateKey))
        let unique = imported.filter { keys.insert($0.duplicateKey).inserted }
        guard commit(transactions + unique) else { return nil }
        return (unique.count, imported.count - unique.count)
    }
    var months: [Date] {
        let calendar = Calendar.current
        let dates = transactions.map { calendar.dateInterval(of: .month, for: $0.date)!.start }
        let current = calendar.dateInterval(of: .month, for: Date())!.start
        return Array(Set(dates + [current])).sorted(by: >)
    }
}

enum DemoTransactions {
    static func make(now: Date = Date(), calendar: Calendar = .current) -> [Transaction] {
        var result: [Transaction] = []
        let templates: [(Int, String, String, Int)] = [
            (1, "Зарплата", "Зарплата", 145000), (2, "Аренда квартиры", "Дом", -42000),
            (3, "ВкусВилл", "Продукты", -2380), (4, "Кофе перед работой", "Кафе", -390),
            (5, "Яндекс Go", "Транспорт", -620), (6, "Перекрёсток", "Продукты", -3450),
            (8, "Ужин с друзьями", "Кафе", -2850), (10, "Подписка на музыку", "Развлечения", -299),
            (12, "Аптека", "Здоровье", -1280), (14, "Lamoda", "Покупки", -6490),
            (16, "Проект на фрилансе", "Зарплата", 24000), (18, "Лента", "Продукты", -4100),
            (20, "Билеты в кино", "Развлечения", -1400), (22, "Метро", "Транспорт", -1200),
            (24, "Обед", "Кафе", -760), (26, "Коммунальные услуги", "Дом", -5600),
            (28, "ВкусВилл", "Продукты", -1870)
        ]
        let start = calendar.dateInterval(of: .month, for: now)!.start
        for offset in 0...2 {
            let month = calendar.date(byAdding: .month, value: -offset, to: start)!
            for (day, description, category, amount) in templates {
                let date = calendar.date(byAdding: .day, value: day - 1, to: month)!
                guard date <= now else { continue }
                result.append(Transaction(date: date, description: description, category: category,
                    amount: Decimal(amount + (amount < 0 ? offset * 25 : 0))))
            }
        }
        return result
    }
}
