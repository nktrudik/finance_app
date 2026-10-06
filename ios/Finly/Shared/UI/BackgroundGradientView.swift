//
//  BackgroundGradientView.swift
//  Finly
//
//  Created by Кирилл on 25.12.2025.
//

import SwiftUI

struct BackgroundGradientView: View {
    var body: some View {
        LinearGradient(
            gradient: Gradient(colors: [
                AppColors.gradientTop,
                AppColors.gradientMiddle,
                AppColors.gradientBottom
            ]),
            startPoint: .top,
            endPoint: .bottom
                )
        .ignoresSafeArea()
    }
}

struct BackgroundGradientView_Previews: PreviewProvider {
    static var previews: some View {
    BackgroundGradientView()
}

}
