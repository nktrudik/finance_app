import SwiftUI

struct HomeFlow: View {
    @State private var month = Date()
    var body: some View { NavigationStack { HomeView(month: $month, onAIRequested: {}) } }
}
