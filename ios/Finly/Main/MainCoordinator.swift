import SwiftUI

struct MainCoordinator: View {
    let onLogout: () -> Void
    @State private var selectedTab = 0
    @State private var month = Calendar.current.dateInterval(of: .month, for: Date())!.start
    @StateObject private var assistant = AIViewModel()

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                HomeView(month: $month, onAIRequested: { selectedTab = 2 })
            }.tabItem { Label("Обзор", systemImage: "chart.pie.fill") }.tag(0)
            NavigationStack { TransactionView() }
                .tabItem { Label("Операции", systemImage: "arrow.left.arrow.right") }.tag(1)
            AIChatView(viewModel: assistant, month: month, isTab: true, onMonthChange: { month = $0 })
                .tabItem { Label("Чат", systemImage: "bubble.left.and.bubble.right.fill") }.tag(2)
            NavigationStack { SettingsView(onLogout: onLogout) }
                .tabItem { Label("Профиль", systemImage: "person.crop.circle") }.tag(3)
        }
    }
}
