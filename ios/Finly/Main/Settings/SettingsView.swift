import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: TransactionStore
    @EnvironmentObject private var subscription: SubscriptionStore
    let onLogout: () -> Void
    @State private var showImport = false
    @State private var showSubscription = false
    @State private var confirmReset = false
    @State private var confirmLogout = false
    @State private var didReset = false
    @AppStorage("finly.appearance") private var appearance = "system"

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                profile
                membership
                FinlyCard {
                    VStack(alignment: .leading, spacing: 14) {
                        Label("Оформление", systemImage: "circle.lefthalf.filled").font(.subheadline.weight(.semibold))
                        Picker("Оформление", selection: $appearance) {
                            Text("Авто").tag("system")
                            Text("Светлое").tag("light")
                            Text("Тёмное").tag("dark")
                        }.pickerStyle(.segmented)
                    }
                }
                sectionTitle("Мои данные", subtitle: "Всё под твоим контролем")
                FinlyCard {
                    VStack(spacing: 18) {
                        HStack(spacing: 14) {
                            tile("internaldrive", color: AppColors.blue)
                            VStack(alignment: .leading, spacing: 4) {
                                Text("История операций").font(.subheadline.weight(.semibold))
                                Text("\(store.transactions.count) операций на устройстве").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "checkmark.shield").foregroundStyle(AppColors.income)
                        }
                        Divider()
                        Button { showImport = true } label: {
                            actionRow("Импортировать CSV", subtitle: "Добавить операции из файла", icon: "square.and.arrow.down", color: AppColors.cyan)
                        }.buttonStyle(.plain)
                        Divider()
                        Button { confirmReset = true } label: {
                            actionRow("Восстановить демоданные", subtitle: "Вернуться к исходному примеру", icon: "arrow.counterclockwise", color: AppColors.purple)
                        }.buttonStyle(.plain)
                    }
                }
                sectionTitle("Сделано для ясности", subtitle: "Finly · учебная версия")
                FinlyCard {
                    VStack(spacing: 18) {
                        HStack { Label("Валюта", systemImage: "rublesign.circle"); Spacer(); Text("Рубли · ₽").foregroundStyle(.secondary) }
                        Divider()
                        HStack { Label("Хранение", systemImage: "lock.shield"); Spacer(); Text("На устройстве").foregroundStyle(.secondary) }
                        Divider()
                        Text("Finly работает без интернета. Демо-помощник объясняет цифры из твоих операций, а выбор тарифа не требует оплаты.")
                            .font(.footnote).foregroundStyle(.secondary).lineSpacing(4).frame(maxWidth: .infinity, alignment: .leading)
                    }.font(.subheadline)
                }
                Button(role: .destructive) { confirmLogout = true } label: {
                    HStack { Image(systemName: "rectangle.portrait.and.arrow.right"); Text("Выйти из аккаунта"); Spacer(); Image(systemName: "arrow.right") }
                        .font(.subheadline.weight(.semibold)).padding(20)
                        .background(AppColors.card, in: RoundedRectangle(cornerRadius: 22))
                }.accessibilityIdentifier("logout")
                Text("При выходе операции и выбранный тариф сохраняются.")
                    .font(.caption2).foregroundStyle(.secondary).frame(maxWidth: .infinity).multilineTextAlignment(.center)
            }.padding(20).frame(maxWidth: 700).frame(maxWidth: .infinity)
        }.navigationTitle("Профиль").navigationBarTitleDisplayMode(.inline).background(FinlyAmbientBackground())
            .sheet(isPresented: $showImport) { CSVUploadGate(onSuccess: {}) }
            .sheet(isPresented: $showSubscription) { SubscriptionView() }
            .confirmationDialog("Заменить все операции демоданными?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Восстановить демоданные", role: .destructive) { didReset = store.resetDemo() }
            } message: { Text("Добавленные и импортированные операции будут удалены.") }
            .confirmationDialog("Выйти из Finly?", isPresented: $confirmLogout, titleVisibility: .visible) {
                Button("Выйти", role: .destructive, action: onLogout)
            }
            .alert("Демоданные восстановлены", isPresented: $didReset) { Button("Отлично", role: .cancel) {} }
    }
    private var profile: some View {
        HStack(spacing: 18) {
            ZStack(alignment: .bottomTrailing) {
                Text("К").font(.system(size: 30, weight: .bold, design: .rounded)).foregroundStyle(.white)
                    .frame(width: 76, height: 76).background(AppColors.hero, in: RoundedRectangle(cornerRadius: 26))
                Image(systemName: subscription.membership.plan.icon).font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.white).frame(width: 24, height: 24).background(AppColors.blue, in: Circle())
                    .overlay(Circle().stroke(AppColors.canvas, lineWidth: 3)).offset(x: 3, y: 3)
            }
            VStack(alignment: .leading, spacing: 7) {
                Text("Кирилл").font(.title2.bold()).fontDesign(.rounded)
                Text("Твои финансы, твои правила").font(.caption).foregroundStyle(.secondary)
                Text("demo · локальный аккаунт").font(.caption2).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }.padding(.vertical, 10)
    }
    private var membership: some View {
        Button { showSubscription = true } label: {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Text("ТВОЙ ТАРИФ FINLY").font(.caption2.weight(.bold)).tracking(1.7).foregroundStyle(.white.opacity(0.75))
                    Spacer()
                    Image(systemName: subscription.membership.plan.icon).font(.title3)
                }
                HStack(alignment: .firstTextBaseline) {
                    Text("Finly \(subscription.membership.plan.title)").font(.title.bold()).fontDesign(.rounded)
                    Spacer()
                    Text("ДЕМО").font(.caption2.weight(.semibold)).padding(.horizontal, 10).padding(.vertical, 6)
                        .background(.white.opacity(0.12), in: Capsule())
                }
                Text(subscription.membership.plan == .free ? "Выбери свой формат Finly" : "\(FinanceFormat.money(subscription.membership.plan.price(for: subscription.membership.period))) / \(subscription.membership.period.unit) · демо-цена")
                    .font(.subheadline).foregroundStyle(.white.opacity(0.8))
                HStack { Text("Посмотреть тарифы").font(.subheadline.weight(.semibold)); Spacer(); Image(systemName: "arrow.up.right") }
                    .padding(.top, 4)
            }.padding(24).foregroundStyle(.white).background(FinlyHeroSurface(color: subscription.membership.plan == .pro ? AppColors.purple : AppColors.gradientTop))
        }.buttonStyle(FinlyPressStyle()).accessibilityIdentifier("openSubscription")
    }
    private func sectionTitle(_ title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 5) { Text(title).font(.headline); Text(subtitle).font(.caption).foregroundStyle(.secondary) }
    }
    private func tile(_ icon: String, color: Color) -> some View {
        Image(systemName: icon).font(.subheadline).foregroundStyle(color).frame(width: 40, height: 40)
            .background(color.opacity(0.08), in: RoundedRectangle(cornerRadius: 13))
    }
    private func actionRow(_ title: String, subtitle: String, icon: String, color: Color) -> some View {
        HStack(spacing: 14) {
            tile(icon, color: color)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(.primary)
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
    }
}
