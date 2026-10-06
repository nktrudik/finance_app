import SwiftUI

@MainActor
final class AppCoordinator: ObservableObject {
    @ViewBuilder
    func start() -> some View { AppRootView() }
}

private struct AppRootView: View {
    @StateObject private var session: DemoSession
    @StateObject private var store: TransactionStore
    @StateObject private var subscription: SubscriptionStore
    @AppStorage("finly.appearance") private var appearance = "system"

    init() {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("--uitesting") {
            let defaults = UserDefaults(suiteName: "finly.ui-tests")!
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("finly-ui-tests.json")
            if arguments.contains("--uitesting-reset") {
                defaults.removePersistentDomain(forName: "finly.ui-tests")
                try? FileManager.default.removeItem(at: url)
            }
            _subscription = StateObject(wrappedValue: SubscriptionStore(defaults: defaults))
            _session = StateObject(wrappedValue: DemoSession(defaults: defaults))
            _store = StateObject(wrappedValue: TransactionStore(repository: JSONTransactionRepository(url: url)))
            return
        }
        #endif
        _subscription = StateObject(wrappedValue: SubscriptionStore())
        _session = StateObject(wrappedValue: DemoSession())
        _store = StateObject(wrappedValue: TransactionStore())
    }

    var body: some View {
        Group {
            switch session.state {
            case .auth:
                AuthCoordinator(onFinish: {})
            case .onboarding:
                OnboardingCoordinator(onFinish: session.finishOnboarding).start()
            case .main:
                MainCoordinator(onLogout: session.logout)
            }
        }
        .environmentObject(session)
        .environmentObject(store)
        .environmentObject(subscription)
        .tint(AppColors.blue)
        .preferredColorScheme(appearance == "dark" ? .dark : appearance == "light" ? .light : nil)
        .environment(\.locale, Locale(identifier: "ru_RU"))
        .alert("Не удалось выполнить действие", isPresented: Binding(
            get: { store.errorMessage != nil },
            set: { if !$0 { store.errorMessage = nil } }
        )) { Button("Понятно", role: .cancel) { store.errorMessage = nil } }
        message: { Text(store.errorMessage ?? "") }
    }
}
