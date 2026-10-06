//
//  AuthViewModel.swift
//  Finly
//
//  Created by Кирилл on 27.12.2025.
//

import Foundation
import Combine

@MainActor
final class AuthViewModel: ObservableObject {
    
    enum State: Equatable {
        case idle
        case loading
        case error(String)
    }
    
    @Published private(set) var state: State = .idle
    
    private let authService: AuthServiceProtocol
    private let tokenStorage: TokenStorageProtocol
    
    init(
        authService: AuthServiceProtocol,
        tokenStorage: TokenStorageProtocol = TokenStorage()
    ) {
        self.authService = authService
        self.tokenStorage = tokenStorage
    }
    
    func login(username: String, password: String) async -> Bool {
        state = .loading
        
        do {
            let token = try await authService.login(
                username: username,
                password: password
            )
            
            tokenStorage.save(token: token)
            state = .idle
            return true
            
        } catch {
            state = .error(error.localizedDescription)
            return false
        }
    }
    
    func register(
        email: String,
        username: String,
        password: String
    ) async -> Bool {
        state = .loading
        
        do {
            try await authService.register(
                email: email,
                username: username,
                password: password
            )
            state = .idle
            return true
        } catch {
            state = .error(error.localizedDescription)
            return false
        }
    }
    
    func validateLoginInput(username: String, password: String) -> Bool {
        guard !username.isEmpty, !password.isEmpty else {
            state = .error("Please enter email and password")
            return false
        }
        return true
    }
    
    func validateRegisterInput(username: String, email: String, password: String) -> Bool {
        guard !username.isEmpty, !email.isEmpty, !password.isEmpty else {
            state = .error("Please enter username, email and password")
            return false
        }
        return true
    }
}
