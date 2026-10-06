import Foundation
import Combine

enum FinlyPlan: String, CaseIterable, Codable, Identifiable {
    case free, plus, pro
    var id: String { rawValue }
    var title: String {
        switch self { case .free: return "Free"; case .plus: return "Plus"; case .pro: return "Pro" }
    }
    var subtitle: String {
        switch self {
        case .free: return "Начни с простого"
        case .plus: return "Больше ясности каждый день"
        case .pro: return "Финансовая картина целиком"
        }
    }
    var icon: String {
        switch self { case .free: return "leaf.fill"; case .plus: return "sparkles"; case .pro: return "crown.fill" }
    }
    func price(for period: BillingPeriod) -> Decimal {
        switch (self, period) {
        case (.free, _): return 0
        case (.plus, .monthly): return 299
        case (.plus, .yearly): return 2490
        case (.pro, .monthly): return 599
        case (.pro, .yearly): return 4990
        }
    }
    var features: [String] {
        switch self {
        case .free: return ["Учёт доходов и расходов", "Импорт операций из CSV", "Сводка за месяц"]
        case .plus: return ["Всё из Free", "Аналитика по категориям", "Сравнение месяцев", "Чат с помощником Finly"]
        case .pro: return ["Всё из Plus", "Вся история операций", "Обзор каждого месяца", "Единая картина доходов и расходов"]
        }
    }
    var annualSavingsPercent: Int {
        guard self != .free else { return 0 }
        let monthlyTotal = NSDecimalNumber(decimal: price(for: .monthly) * 12).doubleValue
        let annual = NSDecimalNumber(decimal: price(for: .yearly)).doubleValue
        return Int(((monthlyTotal - annual) / monthlyTotal * 100).rounded())
    }
}

enum BillingPeriod: String, CaseIterable, Codable, Identifiable {
    case monthly, yearly
    var id: String { rawValue }
    var title: String { self == .monthly ? "Месяц" : "Год" }
    var unit: String { self == .monthly ? "месяц" : "год" }
}

struct DemoMembership: Codable, Equatable {
    var plan: FinlyPlan = .free
    var period: BillingPeriod = .monthly
}

@MainActor
final class SubscriptionStore: ObservableObject {
    @Published private(set) var membership: DemoMembership
    private let defaults: UserDefaults
    private let key = "finly.demo.membership"
    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        membership = defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(DemoMembership.self, from: $0) } ?? DemoMembership()
    }
    func select(_ plan: FinlyPlan, period: BillingPeriod) {
        let value = DemoMembership(plan: plan, period: plan == .free ? .monthly : period)
        guard let data = try? JSONEncoder().encode(value) else { return }
        defaults.set(data, forKey: key)
        membership = value
    }
}
