//
//  FinlyApp.swift
//  Finly
//
//  Created by Кирилл on 25.12.2025.
//

import SwiftUI

@main
struct FinlyApp: App {
    @StateObject private var appCoordinator = AppCoordinator()
    
    var body: some Scene {
        WindowGroup {
            appCoordinator.start()
        }
    }
}
