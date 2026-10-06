//
//  AIMessage.swift
//  Finly
//
//  Created by Кирилл on 09.01.2026.
//

import Foundation

struct AIMessage: Identifiable, Equatable {
    enum Role {
        case user
        case assistant
    }
    
    let id = UUID()
    let role: Role
    let text: String
}
