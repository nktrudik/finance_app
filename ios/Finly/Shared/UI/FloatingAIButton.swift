//
//  FloatingAIButton.swift
//  Finly
//
//  Created by Кирилл on 09.01.2026.
//

import SwiftUI

struct FloatingAIButton: View {
    
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.blue,
                                Color.purple
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                
                Image(systemName: "sparkles")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .frame(width: 56, height: 56)
            .shadow(
                color: .black.opacity(0.25),
                radius: 10,
                y: 6
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("AI Assistant")
    }
}

struct FloatingAIButton_Previews: PreviewProvider {
    static var previews: some View {
    ZStack {
        Color.gray.opacity(0.15)
            .ignoresSafeArea()

        VStack {
            Spacer()
            HStack {
                Spacer()
                FloatingAIButton {
                    print("AI tapped")
                }
                .padding(.trailing, 20)
                .padding(.bottom, 20)
            }
        }
    }
}

}
