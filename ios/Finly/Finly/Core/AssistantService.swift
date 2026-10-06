import Foundation

protocol AssistantService {
    func reply(to question: String, transactions: [Transaction], month: Date) -> String
}

struct DemoAssistantService: AssistantService {
    func reply(to question: String, transactions: [Transaction], month: Date) -> String {
        let q = question.lowercased()
        let summary = FinanceSummary(transactions: transactions, month: month)
        if q.contains("сравн") || q.contains("прошл") || q.contains("измен") {
            let previous = Calendar.current.date(byAdding: .month, value: -1, to: month)!
            let before = FinanceSummary(transactions: transactions, month: previous)
            guard !summary.transactions.isEmpty, !before.transactions.isEmpty else {
                return "Для сравнения нужны операции за \(FinanceFormat.month(month)) и \(FinanceFormat.month(previous)). Добавь их вручную или импортируй CSV."
            }
            let delta = summary.expenses - before.expenses
            return "\(FinanceFormat.month(month)): расходы \(FinanceFormat.money(summary.expenses)).\n\(FinanceFormat.month(previous)): \(FinanceFormat.money(before.expenses)).\n\n\(delta == 0 ? "Расходы не изменились." : "Расходы \(delta > 0 ? "выросли" : "снизились") на \(FinanceFormat.money(delta < 0 ? -delta : delta)).") Сравнение учитывает все имеющиеся операции каждого месяца; текущий месяц может быть неполным."
        }
        if q.contains("категор") || q.contains("больш") || q.contains("куда") {
            guard !summary.categories.isEmpty else { return "За выбранный месяц расходов пока нет. Добавь операции, и я покажу крупнейшие категории." }
            let lines = summary.categories.prefix(3).map { "• \($0.category): \(FinanceFormat.money($0.amount))" }.joined(separator: "\n")
            return "Крупнейшие категории за \(FinanceFormat.month(month)):\n\n\(lines)\n\nОбщие расходы: \(FinanceFormat.money(summary.expenses))."
        }
        if q.contains("расход") || q.contains("потрат") || q.contains("доход") || q.contains("итог") {
            return "\(FinanceFormat.month(month))\n\nДоходы: \(FinanceFormat.money(summary.income))\nРасходы: \(FinanceFormat.money(summary.expenses))\nРазница: \(FinanceFormat.money(summary.difference))\n\nЭто расчёт по операциям в приложении, а не остаток на банковском счёте."
        }
        return "Я демо-помощник и считаю по данным Finly. Могу показать расходы и доходы, крупнейшие категории или сравнить выбранный месяц с предыдущим. Попробуй один из быстрых вопросов ниже."
    }
}
