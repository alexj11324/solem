import SwiftUI

struct GlassCountdown: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast

    let seconds: Int
    var isUnlimited = false
    var isElapsed = false
    var remainingFraction: Double?
    let width: CGFloat
    let theme: SolemTheme

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: width * 0.165, style: .continuous)
        let digits = String(format: "%02d:%02d", seconds / 60, seconds % 60)
        let time = Text(verbatim: isUnlimited ? "∞" : digits)
            .font(.system(size: width * 0.312, weight: .light))
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.horizontal, width * 0.075)
            .frame(width: width, height: width * 0.40)
            .overlay(alignment: .bottom) {
                if let remainingFraction {
                    remainingTicks(fraction: remainingFraction)
                        .padding(.bottom, width * 0.04)
                        .accessibilityHidden(true)
                }
            }
            .accessibilityLabel(isElapsed ? "Elapsed time" : "Time remaining")
            .accessibilityValue(isUnlimited ? "Unlimited" : Duration.seconds(seconds).formatted(.units(allowed: [.hours, .minutes, .seconds])))
        if reduceTransparency || contrast == .increased {
            time.foregroundStyle(theme.foreground)
                .background(theme.base, in: shape)
        } else if #available(iOS 26.0, *) {
            time.foregroundStyle(theme.foreground.opacity(theme == .dusk ? 0.76 : 0.96)
                .shadow(.inner(color: .white.opacity(0.75), radius: 0.4, y: 0.8))
                .shadow(.inner(color: .black.opacity(0.5), radius: 0.5, y: -0.7)))
                .shadow(color: .black.opacity(theme.isDark ? 0.26 : 0), radius: 0.6, y: 0.8)
                .glassEffect(theme.engine.isPhotoFilter ? .regular : .clear, in: shape)
                .environment(\.colorScheme, theme.isDark ? .dark : .light)
        } else {
            time.foregroundStyle(theme.foreground)
                .solemGlassEffect(in: shape)
        }
    }

    private func remainingTicks(fraction: Double) -> some View {
        let count = 40
        let filled = Int((fraction * Double(count)).rounded(.up))
        return HStack(spacing: width * 0.0105) {
            ForEach(0..<count, id: \.self) { index in
                Capsule()
                    .fill(theme.foreground.opacity(index < filled ? 0.8 : 0.18))
            }
        }
        .frame(width: width * 0.74, height: width * 0.023)
    }
}

extension View {
    @ViewBuilder
    func timerButtonStyle(shape: ButtonBorderShape = .capsule) -> some View {
        if #available(iOS 26.0, *) {
            buttonStyle(.glass(.clear)).buttonBorderShape(shape)
        } else {
            buttonStyle(.bordered).buttonBorderShape(shape)
        }
    }

    @ViewBuilder
    func solemGlassEffect(in shape: some Shape) -> some View {
        if #available(iOS 26.0, *) {
            glassEffect(.clear, in: shape)
        } else {
            background(.regularMaterial, in: shape)
        }
    }
}
