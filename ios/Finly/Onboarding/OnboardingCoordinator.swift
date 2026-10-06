import SwiftUI

struct OnboardingCoordinator {
    let onFinish: () -> Void
    func start() -> some View { OnboardingView(onFinish: onFinish) }
}

private struct OnboardingView: View {
    let onFinish: () -> Void
    var body: some View {
        ZStack {
            AppColors.canvas.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    Image(systemName: "sparkles").font(.system(size: 40)).foregroundStyle(AppColors.blue)
                        .padding(24).background(AppColors.blue.opacity(0.08), in: RoundedRectangle(cornerRadius: 28))
                    Text("Начнём с ясности").font(.largeTitle.bold())
                    Text("Мы подготовили демоданные. Исследуй Finly, затем добавь свои операции.")
                        .font(.title3).foregroundStyle(.secondary)
                    FinlyCard {
                        VStack(alignment: .leading, spacing: 24) {
                            feature("chart.xyaxis.line", "Всё на одном экране", "Доходы, расходы и категории за месяц.")
                            feature("square.and.arrow.down", "Твои данные — твой выбор", "Импортируй CSV или добавляй операции вручную.")
                            feature("sparkles", "Помощник рядом", "Демо-помощник объяснит цифры из приложения.")
                        }
                    }
                    PrimaryButton(title: "Открыть мои финансы", action: onFinish).accessibilityIdentifier("finishOnboarding")
                    Text("Демо работает без интернета и не подключается к банковским счетам.")
                        .font(.caption).foregroundStyle(.secondary)
                }.padding(28).padding(.top, 30).frame(maxWidth: 560).frame(maxWidth: .infinity)
            }
        }
    }
    private func feature(_ icon: String, _ title: String, _ subtitle: String) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: icon).font(.title2).foregroundStyle(AppColors.blue).frame(width: 28)
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.headline)
                Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
            }
        }
    }
}
