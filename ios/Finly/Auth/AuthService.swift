//
//  AuthService.swift
//  Finly
//
//  Created by Кирилл on 27.12.2025.
//

import Foundation

protocol AuthServiceProtocol {
    func login(
        username: String,
        password: String
    ) async throws -> String
    
    func register(
        email: String,
        username: String,
        password: String
    ) async throws
}

final class AuthService: AuthServiceProtocol {
    func login(
        username: String,
        password: String
    ) async throws -> String {
        
        let url = APIConfig.baseURL
            .appendingPathComponent("/api/v1/auth/login")
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body = [
            "username": username,
            "password": password
        ]
        
        request.httpBody = try JSONEncoder().encode(body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        try validate(response: response)
        
        let decoded = try JSONDecoder().decode(TokenResponse.self, from: data)
        return decoded.accessToken
    }
    
    func register(
        email: String,
        username: String,
        password: String
    ) async throws {
        
        let url = APIConfig.baseURL
            .appendingPathComponent("/api/v1/auth/register")
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body = [
            "username": username,
            "email": email,
            "password": password
        ]
        
        request.httpBody = try JSONEncoder().encode(body)
        
        let (_, response) = try await URLSession.shared.data(for: request)
        
        try validate(response: response)
    }
    
    private func validate(response: URLResponse) throws {
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AuthError.invalidResponse
        }
        
        switch httpResponse.statusCode {
        case 200, 201:
            return
        case 422:
            throw AuthError.validation
        default:
            throw AuthError.serverError(code: httpResponse.statusCode)
        }
    }
    
    
}
