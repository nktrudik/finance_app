import SwiftUI

struct SubscriptionView: View {
    @EnvironmentObject private var subscription: SubscriptionStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var period: BillingPeriod = .yearly
    @State private var selectedPlan: FinlyPlan = .plus
    @State private var showConfirmation = false
    private var isCurrent: Bool {
        subscription.membership.plan == selectedPlan && (selectedPlan == .free || subscription.membership.period == period)
    }
    private var accent: Color { selectedPlan == .pro ? AppColors.purple : AppColors.gradientTop }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    intro
                    Picker("Период", selection: $period) {
                        Text("Месяц").tag(BillingPeriod.monthly)
                        Text("Год · выгоднее").tag(BillingPeriod.yearly)
                    }.pickerStyle(.segmented).accessibilityIdentifier("billingPeriod")
                    planPicker
                    spotlight
                    benefits
                    demoNotice
                }.padding(20).padding(.bottom, 8).frame(maxWidth: 640).frame(maxWidth: .infinity)
            }.background(FinlyAmbientBackground()).navigationTitle("Тарифы Finly").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Готово") { dismiss() } } }
                .safeAreaInset(edge: .bottom, spacing: 0) { footer }
                .sensoryFeedback(.selection, trigger: selectedPlan)
                .sensoryFeedback(.selection, trigger: period)
                .onAppear {
                    if subscription.membership.plan != .free {
                        selectedPlan = subscription.membership.plan
                        period = subscription.membership.period
                    }
                }
                .alert("Finly \(selectedPlan.title) выбран", isPresented: $showConfirmation) {
                    Button("Отлично", role: .cancel) { dismiss() }
                } message: { Text("Тариф сохранён в демо-режиме. Оплата не требуется.") }
        }
    }
    private var intro: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("FINLY MEMBERSHIP", systemImage: "sparkles").font(.caption.weight(.semibold)).tracking(1.5).foregroundStyle(AppColors.blue)
            Text("Твой Finly.\nВ твоём ритме.").font(.largeTitle.bold()).fontDesign(.rounded)
            Text("Три формата. Выбери свой.").font(.subheadline).foregroundStyle(.secondary)
        }.padding(.top, 8)
    }
    private var planPicker: some View {
        HStack(spacing: 10) {
            ForEach(FinlyPlan.allCases) { plan in
                let selected = selectedPlan == plan
                Button {
                    withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) { selectedPlan = plan }
                } label: {
                    VStack(spacing: 10) {
                        Image(systemName: plan.icon).font(.title3).foregroundStyle(selected ? AppColors.blue : .secondary)
                        Text(plan.title).font(.subheadline.weight(.semibold)).foregroundStyle(.primary)
                        Text(plan == .free ? "0 ₽" : FinanceFormat.money(plan.price(for: period)))
                            .font(.caption.weight(.medium)).foregroundStyle(.secondary).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
                    }.padding(.vertical, 16).frame(maxWidth: .infinity)
                        .background(selected ? AppColors.blue.opacity(0.065) : AppColors.card, in: RoundedRectangle(cornerRadius: 21))
                        .overlay(RoundedRectangle(cornerRadius: 21).stroke(selected ? AppColors.blue : .primary.opacity(0.05), lineWidth: selected ? 1.5 : 1))
                }.buttonStyle(FinlyPressStyle()).accessibilityIdentifier("plan-\(plan.rawValue)")
                    .accessibilityLabel("Finly \(plan.title), \(plan == .free ? "бесплатно" : FinanceFormat.money(plan.price(for: period)) + " за " + period.unit)")
                    .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }
    private var spotlight: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Label("FINLY \(selectedPlan.title.uppercased())", systemImage: selectedPlan.icon)
                    .font(.caption.weight(.semibold)).tracking(1.3)
                Spacer()
                if selectedPlan == .plus {
                    Text("ПОПУЛЯРНЫЙ").font(.caption2.weight(.semibold)).padding(.horizontal, 10).padding(.vertical, 7)
                        .background(.white.opacity(0.12), in: Capsule())
                }
            }.foregroundStyle(.white.opacity(0.85))
            VStack(alignment: .leading, spacing: 8) {
                Text(selectedPlan == .free ? "Бесплатно" : FinanceFormat.money(selectedPlan.price(for: period)))
                    .font(.system(.largeTitle, design: .rounded, weight: .bold)).monospacedDigit().contentTransition(.numericText())
                Text(selectedPlan == .free ? "Для знакомства с твоими финансами" : "за \(period.unit) · демонстрационная цена")
                    .font(.subheadline).foregroundStyle(.white.opacity(0.75))
            }
            if selectedPlan != .free && period == .yearly {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.down.right")
                    Text("На \(selectedPlan.annualSavingsPercent)% меньше, чем 12 месяцев")
                }.font(.caption.weight(.semibold)).padding(.horizontal, 12).padding(.vertical, 9)
                    .background(.white.opacity(0.12), in: Capsule())
                Text("В среднем \(FinanceFormat.money(selectedPlan.price(for: period) / 12)) / месяц. Цена выше указана за весь год.")
                    .font(.caption2).foregroundStyle(.white.opacity(0.7))
            } else {
                Text(selectedPlan.subtitle).font(.caption).foregroundStyle(.white.opacity(0.8))
            }
        }.padding(24).frame(maxWidth: .infinity, alignment: .leading).foregroundStyle(.white)
            .background(FinlyHeroSurface(color: accent))
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: selectedPlan)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: period)
    }
    private var benefits: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text(selectedPlan.subtitle).font(.headline)
                Spacer()
                if subscription.membership.plan == selectedPlan {
                    Image(systemName: "checkmark.seal.fill").foregroundStyle(AppColors.blue).accessibilityLabel("Твой текущий тариф")
                }
            }
            ForEach(selectedPlan.features, id: \.self) { feature in
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "checkmark").font(.subheadline.weight(.semibold)).foregroundStyle(AppColors.blue)
                        .frame(width: 20)
                    Text(feature).font(.subheadline)
                }
            }
        }.padding(22).frame(maxWidth: .infinity, alignment: .leading).background(AppColors.card, in: RoundedRectangle(cornerRadius: 24))
    }
    private var demoNotice: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "hand.raised").foregroundStyle(AppColors.blue)
            VStack(alignment: .leading, spacing: 6) {
                Text("Демо-выбор, без оплаты").font(.caption.weight(.semibold))
                Text("Все функции открыты на любом тарифе. Цены и состав планов — пример оформления. Списаний и автопродления нет.")
                    .font(.caption).foregroundStyle(.secondary).lineSpacing(3)
            }
        }.padding(.horizontal, 2)
    }
    private var footer: some View {
        VStack(spacing: 9) {
            PrimaryButton(title: isCurrent ? "Текущий тариф" : "Выбрать Finly \(selectedPlan.title)", icon: isCurrent ? "checkmark" : "arrow.right") {
                subscription.select(selectedPlan, period: period)
                showConfirmation = true
            }.disabled(isCurrent).opacity(isCurrent ? 0.6 : 1).accessibilityIdentifier("activatePlan")
            Text("Без оплаты · выбор можно изменить в любой момент").font(.caption2).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }.padding(16).finlyGlass(radius: 28).padding(.horizontal, 12).padding(.top, 10).padding(.bottom, 6)
    }
}
