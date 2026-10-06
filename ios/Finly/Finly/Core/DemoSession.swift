import Foundation
import Combine

@MainActor
final class DemoSession: ObservableObject {
    enum State: Equatable { case auth, onboarding, main }
    @Published private(set) var state: State
    private let defaults: UserDefaults
    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let loggedIn = defaults.bool(forKey: "finly.demo.loggedIn")
        state = loggedIn ? (defaults.bool(forKey: "finly.onboarding.completed") ? .main : .onboarding) : .auth
    }
    func login(username: String, password: String) -> Bool {
        guard username.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == "demo", password == "finly2026" else { return false }
        defaults.set(true, forKey: "finly.demo.loggedIn")
        state = defaults.bool(forKey: "finly.onboarding.completed") ? .main : .onboarding
        return true
    }
    func finishOnboarding() {
        defaults.set(true, forKey: "finly.onboarding.completed")
        state = .main
    }
    func logout() {
        defaults.set(false, forKey: "finly.demo.loggedIn")
        state = .auth
    }
}
