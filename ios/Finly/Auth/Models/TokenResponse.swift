//
//  TokenResponse.swift
//  Finly
//
//  Created by Кирилл on 30.12.2025.
//

import Foundation

struct TokenResponse: Decodable {
    let accessToken: String
    let tokenType: String
    
    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case tokenType = "token_type"
    }
}
