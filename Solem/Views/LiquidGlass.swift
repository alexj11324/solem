import SwiftUI

extension SolemTheme {
    var needsTimerContrast: Bool {
        let effect = engine
        return effect.isPhotoFilter || effect == .dusk
    }

    // Dusk has a dark lower edge, but the controls are over its bright sky.
    var timerScheme: ColorScheme { engine == .dusk || !isDark ? .light : .dark }
    var timerForeground: Color { timerScheme == .dark ? .white : .black }
    var timerBackground: Color { timerScheme == .dark ? .black : .white }
}

struct GlassCountdown: View {
    let seconds: Int
    var isUnlimited = false
    var isElapsed = false
    var remainingFraction: Double?
    let width: CGFloat
    let theme: SolemTheme

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: width * 0.165, style: .continuous)
        let digits = String(format: "%02d:%02d", seconds / 60, seconds % 60)
        Text(verbatim: isUnlimited ? "∞" : digits)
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
            .solemGlassEffect(in: shape, theme: theme)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(isElapsed ? LocalizedStringKey("Elapsed time") : LocalizedStringKey("Time remaining"))
            .accessibilityValue(isUnlimited ? String(localized: "Unlimited") : Duration.seconds(seconds).formatted(.units(allowed: [.hours, .minutes, .seconds])))
    }

    private func remainingTicks(fraction: Double) -> some View {
        let count = 40
        let filled = Int((fraction * Double(count)).rounded(.up))
        return HStack(spacing: width * 0.0105) {
            ForEach(0..<count, id: \.self) { index in
                Capsule()
                    .fill(theme.timerForeground.opacity(index < filled ? 0.8 : 0.18))
            }
        }
        .frame(width: width * 0.74, height: width * 0.023)
    }
}

private struct TimerGlass<S: Shape>: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    let shape: S
    let theme: SolemTheme

    func body(content: Content) -> some View {
        let label = content.foregroundStyle(theme.timerForeground)
        if reduceTransparency || contrast == .increased {
            label.background(theme.timerBackground, in: shape)
        } else if #available(iOS 26.0, *) {
            label
                .shadow(color: theme.timerBackground.opacity(theme.needsTimerContrast ? 0.48 : 0), radius: 1, y: 0.5)
                .glassEffect(.clear, in: shape)
                .environment(\.colorScheme, theme.timerScheme)
        } else {
            label.background(.regularMaterial, in: shape)
                .environment(\.colorScheme, theme.timerScheme)
        }
    }
}

extension View {
    func solemGlassEffect(in shape: some Shape, theme: SolemTheme) -> some View {
        modifier(TimerGlass(shape: shape, theme: theme))
    }

    @ViewBuilder
    func timerButtonStyle(shape: ButtonBorderShape = .capsule, theme: SolemTheme? = nil) -> some View {
        if #available(iOS 26.0, *) {
            let buttons = buttonStyle(.glass(.clear)).buttonBorderShape(shape)
            if let theme {
                buttons
                    .foregroundStyle(theme.timerForeground.shadow(.drop(
                        color: theme.timerBackground.opacity(theme.needsTimerContrast ? 0.55 : 0), radius: 1, y: 0.5)))
                    .environment(\.colorScheme, theme.timerScheme)
            } else {
                buttons
            }
        } else if let theme, theme.needsTimerContrast {
            buttonStyle(.borderedProminent).tint(theme.timerBackground).buttonBorderShape(shape)
                .foregroundStyle(theme.timerForeground)
        } else {
            buttonStyle(.bordered).buttonBorderShape(shape)
        }
    }
}
