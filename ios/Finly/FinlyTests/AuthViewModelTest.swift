//
//  AuthViewModelTest.swift
//  FinlyTests
//
//  Created by Кирилл on 13.01.2026.
//

import XCTest
@testable import Finly

@MainActor
final class AuthViewModelTest: XCTestCase {
    func test_validateLoginInput_emptyFields_setsErrorState() {
        // Arrange - подготовка (моки, VM, данные)
        let authService = MockAuthService(result: .success(token: "token"))
        let tokenStorage = MockTokenStorage()
        let viewModel = AuthViewModel(authService: authService, tokenStorage: tokenStorage)
        
        // Act - вызов метода
        let isValid = viewModel.validateLoginInput(username: "", password: "")
        
        // Assert - проверка результата
        XCTAssertFalse(isValid)
        XCTAssertEqual(viewModel.state, .error("Please enter email and password"))
    }
    
    func test_validateLoginInput_validUnput_keepsIdleState() {
        // Arrange
        let viewModel = AuthViewModel(authService: MockAuthService(result: .success(token: "token")), tokenStorage: MockTokenStorage())
        
        // Act
        let isValid = viewModel.validateLoginInput(username: "kirill", password: "1234")
        
        // Assert
        XCTAssertTrue(isValid)
    }
    
    func test_login_success_saveToken_andReturnsTrue() async {
        // Arrange
        let token = "test_token"
        let authService = MockAuthService(result: .success(token: token))
        let tokenStorage = MockTokenStorage()
        let viewModel = AuthViewModel(authService: authService, tokenStorage: tokenStorage)
        
        // Act
        let result = await viewModel.login(username: "kirill", password: "1234")
        
        // Assert
        XCTAssertTrue(result)
        XCTAssertEqual(tokenStorage.savedToken, token)
        XCTAssertEqual(viewModel.state, .idle)
    }
    
    func test_login_failure_setsErrorState_andReturnsFalse() async {
        // Arrange
        let error = URLError(.badServerResponse)
        let authService = MockAuthService(result: .failure(error))
        let tokenStorage = MockTokenStorage()
        let viewModel = AuthViewModel(authService: authService, tokenStorage: tokenStorage)
        
        // Act
        let result = await viewModel.login(username: "kirill", password: "wrong_password")
        
        // Assert
        XCTAssertFalse(result)
        XCTAssertNil(tokenStorage.savedToken)
        
        if case .error = viewModel.state {
            // ok
        } else {
            XCTFail("Expected error state, got \(viewModel.state)")
        }
    }
    
    func test_register_success_returnsTrue_andKeepsIdleState() async {
        // Arrange
        let authService = MockAuthService(result: .success(token: "unused"))
        let tokenStorage = MockTokenStorage()
        let viewModel = AuthViewModel(authService: authService, tokenStorage: tokenStorage)
        
        // Act
        let result = await viewModel.register(email: "test@test.com", username: "kirill", password: "12345")
        
        // Assert
        XCTAssertTrue(result)
        XCTAssertEqual(viewModel.state, .idle)
        XCTAssertNil(tokenStorage.savedToken)
    }
    
    func test_register_failure_setsErrorState_andReturnsFalse() async {
        // Arrange
        let error = URLError(.badServerResponse)
        let authService = MockAuthService(result: .failure(error))
        let tokenStorage = MockTokenStorage()
        let viewModel = AuthViewModel(authService: authService, tokenStorage: tokenStorage)
        
        // Act
        let result = await viewModel.register(email: "test@test.com", username: "kirill", password: "12345")
        
        // Assert
        XCTAssertFalse(result)
        
        if case .error = viewModel.state {
            // ok
        } else {
            XCTFail("Expected error state, got \(viewModel.state)")
        }
        
        XCTAssertNil(tokenStorage.savedToken)
    }
}

final class MockAuthService: AuthServiceProtocol {
    
    enum Result {
        case success(token: String)
        case failure(Error)
    }
    
    private let result: Result
    
    init(result: Result) {
        self.result = result
    }
    
    func login(username: String, password: String) async throws -> String {
        switch result {
        case .success(let token):
            return token
        case .failure(let error):
            throw error
        }
    }
    
    func register(
        email: String,
        username: String,
        password: String
    ) async throws {
        switch result {
        case .success(_):
            return
        case .failure(let error):
            throw error
        }
    }
}

final class MockTokenStorage: TokenStorageProtocol {
    private(set) var savedToken: String?
    
    func save(token: String) {
        savedToken = token
    }
    
    func loadToken() -> String? {
        savedToken
    }
    
    func clear() {
        savedToken = nil
    }
}
