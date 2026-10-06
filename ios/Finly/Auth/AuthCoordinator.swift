import SwiftUI

struct AuthCoordinator: View {
    let onFinish: () -> Void
    @State private var showLogin = false
    var body: some View {
        NavigationStack {
            WelcomeView(onLoginEmail: { showLogin = true }, onLoginApple: {}, onRegister: {})
                .navigationDestination(isPresented: $showLogin) {
                    LoginView(onSuccess: onFinish, onBack: { showLogin = false })
                }
        }.preferredColorScheme(.dark)
    }
}
