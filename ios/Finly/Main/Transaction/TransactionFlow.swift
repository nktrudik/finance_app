//
//  TransactionFlow.swift
//  Finly
//
//  Created by Кирилл on 04.01.2026.
//

import SwiftUI

struct TransactionsFlow: View {
    var body: some View {
        NavigationStack {
            TransactionView()
                .navigationTitle("Transactions")
        }
    }
}
