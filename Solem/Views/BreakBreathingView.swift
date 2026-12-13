import SwiftUI

struct BreakBreathingView: View {
    // Always finish on an exhale, even when the break has less than a minute left.
    static func duration(within remaining: TimeInterval) -> TimeInterval {
        let cycle = BreathPhase.cycleLength
        return (min(60, max(0, remaining)) / cycle).rounded(.down) * cycle
    }

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @Environment(\.colorSchemeContrast) private var contrast
    @AccessibilityFocusState(for: .voiceOver) private var cueFocused: Bool
    @State private var secondsRemaining: Int
    @State private var phase = BreathPhase.inhale
    @State private var finished = false

    let theme: SolemTheme
    let interval: DateInterval
    let onFinish: () -> Void

    init(theme: SolemTheme, interval: DateInterval, onFinish: @escaping () -> Void) {
        self.theme = theme
        self.interval = interval
        self.onFinish = onFinish
        _secondsRemaining = State(initialValue: max(0, Int(interval.end.timeIntervalSinceNow.rounded(.up))))
    }

    var body: some View {
        VStack(spacing: 0) {
            closeButton
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 18)
                .padding(.top, 6)

            GeometryReader { geometry in
                let stage = min(260, geometry.size.width * 0.64, geometry.size.height * 0.39)
                let spacing: CGFloat = geometry.size.height < 360 ? 10 : 22
                ViewThatFits(in: .vertical) {
                    practiceContent(stage: stage, spacing: spacing)
                        .fixedSize(horizontal: false, vertical: true)
                    ScrollView {
                        practiceContent(stage: stage, spacing: spacing)
                            .padding(.vertical, 8)
                    }
                }
                .padding(.horizontal, 20)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background { backdrop.ignoresSafeArea().accessibilityHidden(true) }
        .foregroundStyle(theme.foreground)
        .environment(\.colorScheme, theme.isDark ? .dark : .light)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape, finish)
        .onAppear { cueFocused = true }
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            await updatePractice()
        }
    }

    private var solidBackground: Bool { reduceTransparency || contrast == .increased }

    @ViewBuilder
    private var backdrop: some View {
        if solidBackground {
            theme.base
        } else {
            let veil: Color = theme.isDark ? .black : .white
            LinearGradient(
                stops: [
                    .init(color: veil.opacity(0.82), location: 0),
                    .init(color: veil.opacity(0.76), location: 0.28),
                    .init(color: veil.opacity(0.58), location: 0.5),
                    .init(color: veil.opacity(0.76), location: 0.72),
                    .init(color: veil.opacity(0.82), location: 1)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }

    private var closeButton: some View {
        Button(action: finish) {
            Image(systemName: "xmark")
                .font(.system(size: 15, weight: .semibold))
                .frame(width: 40, height: 40)
                .background {
                    if solidBackground {
                        Circle().fill(theme.foreground.opacity(0.12))
                    } else {
                        Circle().fill(.clear).solemGlassEffect(in: Circle())
                    }
                }
                .frame(width: 48, height: 48)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Close breathing exercise")
        .keyboardShortcut(.cancelAction)
    }

    private func practiceContent(stage: CGFloat, spacing: CGFloat) -> some View {
        VStack(spacing: spacing) {
            ZStack {
                // Reserve both line heights so the orb stays centered when a cue wraps.
                Text(BreathPhase.inhale.cue).hidden().accessibilityHidden(true)
                Text(BreathPhase.exhale.cue).hidden().accessibilityHidden(true)
                Text(phase.cue)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($cueFocused)
                    .accessibilityIdentifier("breathingCue")
            }
            .font(.largeTitle.weight(.medium))
            .multilineTextAlignment(.center)

            Group {
                if reduceMotion || scenePhase != .active || finished {
                    breathingOrb(size: stage, expansion: 0.46)
                } else {
                    TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { context in
                        let position = BreathPhase.position(at: context.date.timeIntervalSince(interval.start))
                        breathingOrb(size: stage, expansion: position.expansion)
                    }
                }
            }
            .frame(width: stage, height: stage)
            .accessibilityHidden(true)
            .allowsHitTesting(false)

            Text(Duration.seconds(secondsRemaining).formatted(.time(pattern: .minuteSecond)))
                .font(.title2.weight(.medium))
                .monospacedDigit()
                .foregroundStyle(theme.foreground.opacity(0.86))
                .accessibilityLabel("Breathing time remaining")
                .accessibilityValue(Duration.seconds(secondsRemaining).formatted(.units(allowed: [.minutes, .seconds])))
                .accessibilityAddTraits(.updatesFrequently)
                .accessibilityIdentifier("breathingTimeRemaining")
        }
    }

    private func breathingOrb(size: CGFloat, expansion: Double) -> some View {
        let accent = theme.accent
        return ZStack {
            Circle()
                .fill(RadialGradient(
                    stops: [
                        .init(color: accent.opacity(0.34), location: 0.60),
                        .init(color: accent.opacity(0.17), location: 0.80),
                        .init(color: accent.opacity(0), location: 1)
                    ],
                    center: .center,
                    startRadius: 0,
                    endRadius: size / 2
                ))
            Circle()
                .strokeBorder(
                    LinearGradient(
                        colors: [accent, theme.foreground.opacity(theme.isDark ? 0.42 : 0.26)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.25
                )
                .padding(size * 0.06)
                .opacity(0.67 + expansion * 0.26)
            ThemeOrb(theme: theme, size: size * 0.7)
                .overlay { Circle().strokeBorder(theme.foreground.opacity(0.14), lineWidth: 0.75) }
        }
        .frame(width: size, height: size)
        // Scale the artwork and the halo together without moving the text or
        // changing the decoded image size on every frame.
        .scaleEffect(0.80 + expansion * 0.20)
    }

    private func updatePractice() async {
        while !Task.isCancelled && !finished {
            let now = Date.now
            let remaining = interval.end.timeIntervalSince(now)
            secondsRemaining = max(0, Int(remaining.rounded(.up)))
            guard remaining > 0 else {
                finish()
                return
            }

            let position = BreathPhase.position(at: now.timeIntervalSince(interval.start))
            if phase != position.phase {
                phase = position.phase
                if voiceOverEnabled {
                    AccessibilityNotification.Announcement(String(localized: phase.cue)).post()
                }
            }

            let untilNextSecond = remaining - Double(secondsRemaining - 1)
            do {
                try await Task.sleep(for: .seconds(min(untilNextSecond, position.untilNextPhase)))
            } catch {
                return
            }
        }
    }

    private func finish() {
        guard !finished else { return }
        finished = true
        onFinish()
    }

    private enum BreathPhase {
        case inhale, exhale

        private static let inhaleLength = 4.0
        static let cycleLength = 10.0

        var cue: LocalizedStringResource {
            switch self {
            case .inhale: "Breathe in"
            case .exhale: "Breathe out"
            }
        }

        static func position(at elapsed: TimeInterval) -> (phase: Self, expansion: Double, untilNextPhase: TimeInterval) {
            let cycleTime = max(0, elapsed).truncatingRemainder(dividingBy: cycleLength)
            let phase: Self = cycleTime < inhaleLength ? .inhale : .exhale
            let end = phase == .inhale ? inhaleLength : cycleLength
            let start = phase == .inhale ? 0 : inhaleLength
            let progress = (cycleTime - start) / (end - start)
            let easedProgress = (1 - cos(.pi * progress)) / 2
            let expansion = phase == .inhale ? easedProgress : 1 - easedProgress
            return (phase, expansion, end - cycleTime)
        }
    }
}
