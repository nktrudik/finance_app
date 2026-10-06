import Foundation

struct CSVPreview {
    var transactions: [Transaction] = []
    var errors: [String] = []
    var canImport: Bool { !transactions.isEmpty && errors.isEmpty }
}

enum CSVParser {
    static func parse(_ input: String) -> CSVPreview {
        let text = input.replacingOccurrences(of: "\u{FEFF}", with: "")
        let header = text.components(separatedBy: .newlines).first ?? ""
        let delimiter: Character = header.contains(";") ? ";" : ","
        var rows: [[String]] = [], row: [String] = [], field = ""
        var quoted = false, closedQuote = false, errors: [String] = []
        let chars = Array(text.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n"))
        var i = 0
        while i < chars.count {
            let c = chars[i]
            if quoted {
                if c == "\"" {
                    if i + 1 < chars.count && chars[i + 1] == "\"" { field.append("\""); i += 1 }
                    else { quoted = false; closedQuote = true }
                } else { field.append(c) }
            } else if c == delimiter || c == "\n" {
                row.append(field); field = ""; closedQuote = false
                if c == "\n" { rows.append(row); row = [] }
            } else if c == "\"" {
                if field.isEmpty && !closedQuote { quoted = true }
                else { errors.append("Строка \(rows.count + 1): некорректные кавычки.") }
            } else {
                if closedQuote { errors.append("Строка \(rows.count + 1): символ после закрывающей кавычки.") }
                field.append(c)
            }
            i += 1
        }
        if quoted { errors.append("Незакрытые кавычки в CSV.") }
        if !field.isEmpty || !row.isEmpty { row.append(field); rows.append(row) }
        guard let first = rows.first else { return CSVPreview(errors: ["Файл пуст."]) }
        let columns = first.map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
        guard Set(columns).count == columns.count,
              let dateIndex = columns.firstIndex(of: "date"),
              let descriptionIndex = columns.firstIndex(of: "description"),
              let amountIndex = columns.firstIndex(of: "amount") else {
            return CSVPreview(errors: ["Нужны уникальные столбцы date, description, amount; category необязателен."])
        }
        let categoryIndex = columns.firstIndex(of: "category")
        var transactions: [Transaction] = []
        for (offset, values) in rows.dropFirst().enumerated() {
            if values.allSatisfy({ $0.trimmingCharacters(in: .whitespaces).isEmpty }) { continue }
            let line = offset + 2
            guard values.count == columns.count else {
                errors.append("Строка \(line): число полей не совпадает с заголовком."); continue
            }
            let description = values[descriptionIndex].trimmingCharacters(in: .whitespacesAndNewlines)
            guard let date = parseDate(values[dateIndex]), !description.isEmpty,
                  let amount = FinanceFormat.decimal(values[amountIndex]), amount != 0 else {
                errors.append("Строка \(line): проверь дату, описание и ненулевую сумму (до двух знаков после запятой)."); continue
            }
            let category = categoryIndex.map { values[$0].trimmingCharacters(in: .whitespacesAndNewlines) } ?? ""
            transactions.append(Transaction(date: date, description: description,
                category: category.isEmpty ? "Другое" : category, amount: amount))
        }
        if transactions.isEmpty && errors.isEmpty { errors.append("В файле нет операций.") }
        return CSVPreview(transactions: transactions, errors: Array(Set(errors)).sorted())
    }

    private static func parseDate(_ text: String) -> Date? {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        for format in ["yyyy-MM-dd", "dd.MM.yyyy"] {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.calendar = Calendar(identifier: .gregorian)
            formatter.dateFormat = format
            formatter.isLenient = false
            if let date = formatter.date(from: value), formatter.string(from: date) == value { return date }
        }
        return nil
    }
}
