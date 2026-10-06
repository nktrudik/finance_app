//
//  RegisterView.swift
//  Finly
//
//  Created by Кирилл on 27.12.2025.
//

import SwiftUI

struct RegisterView: View {
    
    @StateObject private var viewModel = AuthViewModel(authService: AuthService())
    
    @State private var username = ""
    @State private var email = ""
    @State private var password = ""
    
    let onSuccess: () -> Void
    let onBack: () -> Void
    
    var body: some View {
        ZStack {
            BackgroundGradientView()
            
            VStack(spacing: 24) {
                HStack {
                    Button(action: onBack) {
                        Image(systemName: "chevron.left")
                            .foregroundStyle(.white)
                            .font(.system(size: 18, weight: .semibold))
                    }
                    Spacer()
                }
                
                Spacer()
                    .frame(height: 120)
                
                Text("Create account")
                    .font(.largeTitle.bold())
                    .foregroundStyle(.white)
                
                VStack(spacing: 16) {
                    
                    TextField("Username", text: $username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .padding()
                        .background(.white.opacity(0.15))
                        .cornerRadius(12)
                        .foregroundStyle(.white)
                    
                    TextField("Email", text: $email)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .padding()
                        .background(.white.opacity(0.15))
                        .cornerRadius(12)
                        .foregroundStyle(.white)
                    
                    SecureField("Password", text: $password)
                        .padding()
                        .background(.white.opacity(0.15))
                        .cornerRadius(12)
                        .foregroundStyle(.white)
                    
                }
                
                if case let .error(message) = viewModel.state {
                    Text(message)
                        .foregroundStyle(.red)
                        .font(.footnote)
                }
                
                Button(action: registerTapped) {
                    if viewModel.state == .loading {
                        ProgressView()
                            .tint(.black)
                    } else {
                        Text("Create account")
                            .fontWeight(.semibold)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(Color.white)
                .foregroundStyle(.black)
                .cornerRadius(14)
                .disabled(viewModel.state == .loading)
                
                Spacer()
            }
            .padding(12)
        }
    }
    
    private func registerTapped() {
        guard viewModel.validateRegisterInput(
            username: username,
            email: email,
            password: password
        ) else { return }
        
        Task {
            let success = await viewModel.register(
                email: email,
                username: username,
                password: password
            )
            
            if success {
                onSuccess()
            }
        }
    }
    
}

struct RegisterView_Previews: PreviewProvider {
    static var previews: some View {
    RegisterView(
        onSuccess: {},
        onBack: {}
    )
    .preferredColorScheme(.dark)
}

}
