import SwiftUI

enum AppColors {
    static let gradientTop = Color(red: 0.12, green: 0.43, blue: 0.98)
    static let gradientMiddle = Color(red: 0.08, green: 0.29, blue: 0.68)
    static let gradientBottom = Color(red: 0.025, green: 0.075, blue: 0.20)
    static let blue = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.37, green: 0.60, blue: 1.0, alpha: 1)
            : UIColor(red: 0.12, green: 0.36, blue: 0.88, alpha: 1)
    })
    static let canvas = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark ? .systemGroupedBackground : UIColor(red: 0.95, green: 0.965, blue: 0.99, alpha: 1)
    })
    static let purple = Color(red: 0.48, green: 0.32, blue: 0.86)
    static let cyan = Color(red: 0.10, green: 0.62, blue: 0.76)
    static func category(_ name: String) -> Color {
        switch name {
        case "Продукты": return income
        case "Кафе": return Color(red: 0.83, green: 0.43, blue: 0.19)
        case "Транспорт": return cyan
        case "Дом": return blue
        case "Покупки": return purple
        case "Здоровье": return Color(red: 0.85, green: 0.28, blue: 0.43)
        case "Развлечения": return Color(red: 0.66, green: 0.36, blue: 0.74)
        default: return blue
        }
    }
    static let card = Color(uiColor: .secondarySystemGroupedBackground)
    static let income = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.30, green: 0.85, blue: 0.65, alpha: 1)
            : UIColor(red: 0.02, green: 0.48, blue: 0.36, alpha: 1)
    })
    static let primaryText = Color.white
    static let secondaryText = Color.white.opacity(0.75)
    static let buttonBackground = Color.white
    static let buttonText = gradientBottom
    static let hero = LinearGradient(colors: [gradientTop, gradientMiddle, gradientBottom], startPoint: .topLeading, endPoint: .bottomTrailing)
}

struct FinlyCard<Content: View>: View {
    private let content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }
    var body: some View {
        content.padding(20).frame(maxWidth: .infinity, alignment: .leading)
            .background(AppColors.card, in: RoundedRectangle(cornerRadius: 24))
            .overlay(RoundedRectangle(cornerRadius: 24).stroke(.primary.opacity(0.035)))
            .shadow(color: AppColors.gradientBottom.opacity(0.035), radius: 12, y: 5)
    }
}

struct PrimaryButton: View {
    var title: String
    var icon: String = "arrow.right"
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack { Text(title); Spacer(); Image(systemName: icon) }
                .font(.headline).padding(18).frame(maxWidth: .infinity)
                .foregroundStyle(.white).background(AppColors.gradientMiddle, in: RoundedRectangle(cornerRadius: 20))
        }.buttonStyle(FinlyPressStyle())
    }
}

struct TransactionRow: View {
    var transaction: Transaction
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: FinanceFormat.icon(transaction.category))
                .font(.system(size: 19, weight: .semibold))
                .foregroundStyle(transaction.isIncome ? AppColors.income : AppColors.category(transaction.category))
                .frame(width: 46, height: 46)
                .background((transaction.isIncome ? AppColors.income : AppColors.category(transaction.category)).opacity(0.09), in: RoundedRectangle(cornerRadius: 15))
            VStack(alignment: .leading, spacing: 5) {
                Text(transaction.description).font(.subheadline.weight(.semibold)).foregroundStyle(.primary)
                Text(transaction.category).font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            Text((transaction.isIncome ? "+" : "−") + FinanceFormat.money(transaction.magnitude))
                .font(.subheadline.weight(.semibold)).monospacedDigit()
                .foregroundStyle(transaction.isIncome ? AppColors.income : .primary)
        }.padding(.vertical, 5).accessibilityElement(children: .combine)
            .accessibilityIdentifier("transaction-\(transaction.description)")
    }
}

struct MonthPicker: View {
    @EnvironmentObject private var store: TransactionStore
    @Binding var month: Date
    var body: some View {
        Menu {
            ForEach(store.months, id: \.self) { date in
                Button(FinanceFormat.month(date)) { month = date }
            }
        } label: {
            HStack(spacing: 7) {
                Text(FinanceFormat.month(month)).font(.subheadline.weight(.semibold))
                Image(systemName: "chevron.down").font(.caption.weight(.bold))
            }.padding(.horizontal, 14).padding(.vertical, 13)
                .finlyGlass(radius: 22)
        }.accessibilityLabel("Выбрать месяц: \(FinanceFormat.month(month))")
    }
}
