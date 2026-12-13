import SwiftUI

extension SolemTheme {
    var needsTimerContrast: Bool {
        let effect = engine
        return effect.isPhotoFilter || effect == .dusk
    }
}

struct GlassCountdown: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast

    let seconds: Int
    var isUnlimited = false
    var isElapsed = false
    var remainingFraction: Double?
    let width: CGFloat
    let theme: SolemTheme
    var isPreview = false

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
        Group {
            if reduceTransparency || contrast == .increased {
                time.foregroundStyle(theme.foreground)
                    .background(theme.base, in: shape)
            } else if theme.needsTimerContrast || isPreview {
                // Diffuse background detail behind the digits, including during
                // countdown and count-up when the readout is noninteractive.
                time.foregroundStyle(theme.foreground)
                    .background(.regularMaterial, in: shape)
                    .overlay { shape.strokeBorder(.white.opacity(0.24), lineWidth: 0.7) }
                    .environment(\.colorScheme, theme.isDark ? .dark : .light)
            } else if #available(iOS 26.0, *) {
                time.foregroundStyle(theme.foreground.opacity(0.96)
                    .shadow(.inner(color: .white.opacity(0.75), radius: 0.4, y: 0.8))
                    .shadow(.inner(color: .black.opacity(0.5), radius: 0.5, y: -0.7)))
                    .shadow(color: .black.opacity(theme.isDark ? 0.26 : 0), radius: 0.6, y: 0.8)
                    .glassEffect(.clear, in: shape)
                    .environment(\.colorScheme, theme.isDark ? .dark : .light)
            } else {
                time.foregroundStyle(theme.foreground)
                    .solemGlassEffect(in: shape)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isElapsed ? "Elapsed time" : "Time remaining")
        .accessibilityValue(isUnlimited ? "Unlimited" : Duration.seconds(seconds).formatted(.units(allowed: [.hours, .minutes, .seconds])))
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
    func timerButtonStyle(shape: ButtonBorderShape = .capsule, theme: SolemTheme? = nil) -> some View {
        if let theme, theme.needsTimerContrast {
            if #available(iOS 26.0, *) {
                // The bright sunset crosses both toolbar corners and the timer controls.
                let glass: Glass = theme.engine == .dusk ? .regular.tint(.black.opacity(0.4)) : .regular
                buttonStyle(.glass(glass)).buttonBorderShape(shape)
                    .environment(\.colorScheme, theme.isDark ? .dark : .light)
            } else {
                buttonStyle(.borderedProminent).tint(theme.base).buttonBorderShape(shape)
                    .foregroundStyle(theme.foreground)
            }
        } else if #available(iOS 26.0, *) {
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
