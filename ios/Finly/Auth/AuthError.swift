//
//  AuthError.swift
//  Finly
//
//  Created by Кирилл on 27.12.2025.
//

import Foundation

enum AuthError: LocalizedError {
    case validation
    case serverError(code: Int)
    case invalidResponse
    
    var errorDescription: String? {
        switch self {
        case .validation:
            return "Invalid input data"
        case .invalidResponse:
            return "Invalid server response"
        case .serverError(let code):
            return "Server error (\(code))"
        }
    }
}
