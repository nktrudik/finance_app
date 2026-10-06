import SwiftUI

struct AIFlow: View {
    @StateObject private var viewModel = AIViewModel()
    var body: some View { AIChatView(viewModel: viewModel, month: Date()) }
}
