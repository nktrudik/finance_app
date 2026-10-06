import SwiftUI

struct LoginView: View {
    @EnvironmentObject private var session: DemoSession
    @State private var username = ""
    @State private var password = ""
    @State private var errorText: String?
    @FocusState private var focusedField: Int?
    let onSuccess: () -> Void
    let onBack: () -> Void

    var body: some View {
        ZStack {
            BackgroundGradientView().ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Button(action: onBack) {
                        Image(systemName: "arrow.left").font(.title3).frame(width: 48, height: 48)
                            .background(.white.opacity(0.12), in: Circle())
                    }.accessibilityLabel("Назад")
                    Image("finly_logo").resizable().scaledToFit().frame(width: 76, height: 76).padding(.top, 30)
                    Text("С возвращением").font(.largeTitle.bold())
                    Text("Твоя финансовая картина уже ждёт.").foregroundStyle(AppColors.secondaryText)
                    VStack(spacing: 14) {
                        TextField("Логин", text: $username).textContentType(.oneTimeCode)
                            .textInputAutocapitalization(.never).autocorrectionDisabled()
                            .focused($focusedField, equals: 0).submitLabel(.next)
                            .onSubmit { focusedField = 1 }.accessibilityIdentifier("username")
                        SecureField("Пароль", text: $password).textContentType(.oneTimeCode)
                            .focused($focusedField, equals: 1).submitLabel(.go).onSubmit(login)
                            .accessibilityIdentifier("password")
                    }.padding(20).background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 20))
                    if let errorText { Label(errorText, systemImage: "exclamationmark.circle").font(.footnote).foregroundStyle(.white) }
                    Button(action: login) {
                        HStack { Text("Войти"); Spacer(); Image(systemName: "arrow.right") }.font(.headline)
                            .padding(18).background(.white, in: RoundedRectangle(cornerRadius: 18))
                            .foregroundStyle(AppColors.gradientBottom)
                    }.accessibilityIdentifier("signIn")
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Тестовый аккаунт", systemImage: "sparkles").font(.subheadline.weight(.semibold))
                        Text("Логин: demo   ·   Пароль: finly2026").font(.footnote).textSelection(.enabled)
                        Button("Заполнить реквизиты") { username = "demo"; password = "finly2026"; errorText = nil }
                            .font(.footnote.weight(.semibold)).underline()
                    }.padding(20).frame(maxWidth: .infinity, alignment: .leading)
                        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 20))
                }.padding(28).frame(maxWidth: 540).frame(maxWidth: .infinity)
            }.scrollDismissesKeyboard(.interactively)
        }.foregroundStyle(.white).toolbar(.hidden, for: .navigationBar)
    }
    private func login() {
        focusedField = nil
        guard session.login(username: username, password: password) else {
            errorText = "Проверь логин и пароль. Для демо: demo / finly2026."; return
        }
        focusedField = nil
        onSuccess()
    }
}
