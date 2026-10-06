import SwiftUI

struct FinlyAmbientBackground: View {
    var body: some View {
        ZStack(alignment: .top) {
            AppColors.canvas
            LinearGradient(colors: [AppColors.blue.opacity(0.055), .clear], startPoint: .top, endPoint: .bottom)
                .frame(height: 380)
        }.ignoresSafeArea()
    }
}

struct FinlyHeroSurface: View {
    var color: Color = AppColors.blue
    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .topTrailing) {
                LinearGradient(colors: [color, AppColors.gradientMiddle, AppColors.gradientBottom], startPoint: .topLeading, endPoint: .bottomTrailing)
                Circle().stroke(.white.opacity(0.08), lineWidth: 1).frame(width: 250, height: 250).offset(x: 85, y: -105)
                Circle().stroke(.white.opacity(0.07), lineWidth: 35).frame(width: 170, height: 170).offset(x: 90, y: -50)
                Circle().fill(.white.opacity(0.03)).frame(width: geometry.size.width * 0.9).offset(x: 120, y: 80)
            }
        }.clipShape(RoundedRectangle(cornerRadius: 30))
    }
}

struct FinlyPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.8 : 1)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.985 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

private struct FinlyGlassModifier: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    var radius: CGFloat
    @ViewBuilder func body(content: Content) -> some View {
        if reduceTransparency {
            content.background(AppColors.card, in: RoundedRectangle(cornerRadius: radius))
        } else if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: .rect(cornerRadius: radius))
        } else {
            content.background(.regularMaterial, in: RoundedRectangle(cornerRadius: radius))
        }
    }
}

extension View {
    func finlyGlass(radius: CGFloat = 24) -> some View { modifier(FinlyGlassModifier(radius: radius)) }
}

struct FinlySectionHeader: View {
    let title: String
    var subtitle: String? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.title3.weight(.semibold)).fontDesign(.rounded)
            if let subtitle { Text(subtitle).font(.caption).foregroundStyle(.secondary) }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct FinlyEmptyState: View {
    let icon: String
    let title: String
    let message: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil
    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: icon).font(.system(size: 28, weight: .medium)).foregroundStyle(AppColors.blue)
                .frame(width: 76, height: 76).background(AppColors.blue.opacity(0.065), in: RoundedRectangle(cornerRadius: 25))
            VStack(spacing: 8) {
                Text(title).font(.headline)
                Text(message).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center).lineSpacing(3)
            }
            if let actionTitle, let action {
                Button(actionTitle, action: action).font(.subheadline.weight(.semibold)).padding(.horizontal, 20).padding(.vertical, 13)
                    .background(AppColors.blue.opacity(0.07), in: Capsule())
            }
        }.padding(.vertical, 28).frame(maxWidth: .infinity)
    }
}
