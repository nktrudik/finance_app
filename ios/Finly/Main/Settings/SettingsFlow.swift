//
//  SettingsFlow.swift
//  Finly
//
//  Created by Кирилл on 04.01.2026.
//

import SwiftUI

struct SettingsFlow: View {

    let onLogout: () -> Void

    var body: some View {
        NavigationStack {
            SettingsView(onLogout: onLogout)
                .navigationTitle("Settings")
        }
    }
}
