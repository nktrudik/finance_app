import SwiftUI

struct WelcomeView: View {
    @EnvironmentObject private var session: DemoSession
    @ScaledMetric(relativeTo: .largeTitle) private var titleSize = 44.0
    let onLoginEmail: () -> Void
    let onLoginApple: () -> Void
    let onRegister: () -> Void

    var body: some View {
        ZStack {
            BackgroundGradientView().ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    HStack {
                        Image("finly_logo").resizable().scaledToFit().frame(width: 56, height: 56)
                        Text("finly").font(.system(size: 32, weight: .bold, design: .rounded))
                        Spacer()
                        Text("ДЕМО").font(.caption.weight(.bold)).tracking(2)
                            .padding(10).background(.white.opacity(0.12), in: Capsule())
                    }.padding(.top, 20)
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Твои деньги.\nЯсная картина.")
                            .font(.system(size: titleSize, weight: .bold, design: .rounded))
                            .minimumScaleFactor(0.8)
                        Text("Меньше вопросов о расходах.\nБольше свободы для важного.")
                            .font(.title3).foregroundStyle(AppColors.secondaryText)
                    }.padding(.top, 28)
                    VStack(alignment: .leading, spacing: 20) {
                        HStack {
                            Label("Обзор месяца", systemImage: "chart.bar.xaxis").font(.subheadline)
                            Spacer()
                            Text("ПРИМЕР").font(.caption2.weight(.semibold)).tracking(1)
                        }.foregroundStyle(.white.opacity(0.8))
                        Text("42 580 ₽").font(.system(size: 36, weight: .bold, design: .rounded)).monospacedDigit()
                        Text("расходы под контролем").font(.subheadline).foregroundStyle(.white.opacity(0.7))
                        HStack(alignment: .bottom, spacing: 10) {
                            ForEach(Array([25.0, 48, 32, 65, 40, 78, 55].enumerated()), id: \.offset) { index, height in
                                RoundedRectangle(cornerRadius: 6).fill(.white.opacity(index == 5 ? 0.95 : 0.3))
                                    .frame(maxWidth: .infinity).frame(height: height)
                            }
                        }.frame(height: 78).accessibilityHidden(true)
                    }.padding(24).background(.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 28))
                        .overlay(RoundedRectangle(cornerRadius: 28).stroke(.white.opacity(0.16)))
                    VStack(spacing: 14) {
                        Button { _ = session.login(username: "demo", password: "finly2026") } label: {
                            HStack { Text("Попробовать Finly"); Spacer(); Image(systemName: "arrow.right") }
                                .font(.headline).padding(19).frame(maxWidth: .infinity)
                                .background(.white, in: RoundedRectangle(cornerRadius: 18))
                                .foregroundStyle(AppColors.gradientBottom)
                        }.buttonStyle(.plain).accessibilityIdentifier("demoLogin")
                        Button("Войти по логину", action: onLoginEmail).font(.subheadline.weight(.semibold)).padding(10)
                        Text("Без подключения к банку. Данные хранятся на устройстве.")
                            .font(.caption).foregroundStyle(.white.opacity(0.65)).multilineTextAlignment(.center)
                    }.padding(.top, 8)
                }.padding(.horizontal, 28).padding(.bottom, 24).frame(maxWidth: 540)
                    .frame(maxWidth: .infinity)
            }.scrollIndicators(.hidden)
        }.foregroundStyle(.white).toolbar(.hidden, for: .navigationBar)
    }
}
