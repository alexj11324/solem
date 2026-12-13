import SwiftUI

struct BreakTimerView: View {
    let title: String
    let secondsRemaining: Int
    let isRunning: Bool
    let hasStarted: Bool
    let intervalProgress: IntervalProgress?
    let onIntervals: () -> Void
    let onToggle: () -> Void
    let onSkip: () -> Void
    let onShare: (() -> Void)?
    let onSettings: () -> Void

    private var toggleTitle: LocalizedStringKey {
        if isRunning { return "Pause" }
        return hasStarted ? "Resume" : "Start break"
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                if intervalProgress != nil {
                    Button("Focus & break cycles", action: onIntervals)
                        .accessibilityIdentifier("intervals")
                } else if let onShare {
                    Button("Share", action: onShare)
                        .accessibilityLabel("Share focus")
                }
                Spacer()
                Button("Settings", action: onSettings)
            }
            .buttonStyle(BreakTextButtonStyle())
            .padding(.horizontal, 20)
            .padding(.top, 6)

            ViewThatFits(in: .vertical) {
                VStack(spacing: 0) {
                    Spacer(minLength: 16)
                    countdown
                    Spacer(minLength: 16)
                    controls
                }
                ScrollView {
                    VStack(spacing: 32) {
                        countdown
                        controls
                    }
                    .padding(.vertical, 20)
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 30)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundStyle(BreakPalette.foreground)
        .background { atmosphere.ignoresSafeArea().accessibilityHidden(true).allowsHitTesting(false) }
        .preferredColorScheme(.dark)
    }

    private var countdown: some View {
        VStack(spacing: 6) {
            Text(title)
                .font(.title2.weight(.medium))
                .accessibilityAddTraits(.isHeader)
            BreakReadout(seconds: secondsRemaining, label: "Break time remaining")
                .font(.system(size: 86, weight: .ultraLight))
                .lineLimit(1)
                .minimumScaleFactor(0.60)
                .accessibilityIdentifier("breakTimeRemaining")
        }
        .frame(maxWidth: .infinity)
        .overlay(alignment: .bottom) {
            intervalProgress?.alignmentGuide(.bottom) { $0[.top] - 8 }
        }
        .multilineTextAlignment(.center)
    }

    private var controls: some View {
        HStack(spacing: 14) {
            Button(action: onToggle) {
                ZStack {
                    Text("Pause").hidden().accessibilityHidden(true)
                    Text("Resume").hidden().accessibilityHidden(true)
                    Text(toggleTitle)
                }
            }
            .buttonStyle(BreakTextButtonStyle(filled: true))
            .accessibilityLabel(toggleTitle)

            if hasStarted {
                Button("Skip Break", action: onSkip)
                    .buttonStyle(BreakTextButtonStyle())
            }
        }
        .frame(minHeight: 88, alignment: .bottom)
    }

    private var atmosphere: some View {
        GeometryReader { geometry in
            let shortSide = min(geometry.size.width, geometry.size.height)

            LinearGradient(
                colors: [BreakPalette.deepBlue, BreakPalette.ocean, BreakPalette.seaGreen, BreakPalette.deepBlue],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .overlay {
                RadialGradient(
                    colors: [BreakPalette.mist.opacity(0.28), BreakPalette.mist.opacity(0.09), .clear],
                    center: UnitPoint(x: 0.20, y: 0.28), startRadius: 0,
                    endRadius: shortSide * 1.13
                )
            }
        }
    }
}

private struct BreakReadout: View {
    let seconds: Int
    let label: LocalizedStringKey

    var body: some View {
        let duration = Duration.seconds(seconds)
        Text(duration.formatted(.time(pattern: .minuteSecond)))
            .monospacedDigit()
            .accessibilityLabel(label)
            .accessibilityValue(duration.formatted(.units(allowed: [.hours, .minutes, .seconds])))
            .accessibilityAddTraits(.updatesFrequently)
    }
}

private struct BreakTextButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    var filled = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.medium))
            .foregroundStyle(BreakPalette.foreground)
            .padding(.horizontal, 16)
            .frame(minHeight: 46)
            .background {
                if filled {
                    Capsule()
                        .fill(reduceTransparency ? BreakPalette.control : .white.opacity(0.12))
                        .overlay { Capsule().strokeBorder(.white.opacity(0.16), lineWidth: 1) }
                }
            }
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.62 : 1)
    }
}

private enum BreakPalette {
    static let foreground = Color(red: 0.94, green: 0.98, blue: 0.99)
    static let control = Color(red: 0.18, green: 0.32, blue: 0.36)
    static let deepBlue = Color(red: 0.037, green: 0.107, blue: 0.164)
    static let ocean = Color(red: 0.059, green: 0.198, blue: 0.244)
    static let seaGreen = Color(red: 0.061, green: 0.219, blue: 0.226)
    static let mist = Color(red: 0.51, green: 0.75, blue: 0.81)
}
