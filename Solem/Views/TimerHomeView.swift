import SwiftUI

struct TimerHomeView: View {
    @EnvironmentObject private var store: TimerStore
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var isShowingSettings = false
    @State private var isShowingResetConfirmation = false
    @ScaledMetric(relativeTo: .largeTitle) private var countdownSize = 72

    private var theme: SolemTheme { store.settings.theme }

    var body: some View {
        ZStack {
            MetalThemeBackground(
                theme: theme,
                reduceMotion: reduceMotion,
                isAnimating: scenePhase == .active
            )
            .ignoresSafeArea()
            .accessibilityHidden(true)

            VStack(spacing: 0) {
                topBar
                    .padding(.horizontal, 20)
                    .padding(.top, 8)

                Spacer(minLength: 18)

                ZStack {
                    if showsProgressRing {
                        Circle()
                            .stroke(theme.accent.opacity(0.18), lineWidth: 2)
                            .frame(width: 278, height: 278)

                        Circle()
                            .trim(from: 0, to: sessionProgress)
                            .stroke(theme.accent.opacity(0.78), style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
                            .frame(width: 278, height: 278)
                            .rotationEffect(.degrees(-90))
                            .animation(reduceMotion ? .linear(duration: 0.01) : .easeOut(duration: 0.2), value: sessionProgress)

                        if sessionProgress > 0.001 {
                            Circle()
                                .fill(theme.accent)
                                .frame(width: 7, height: 7)
                                .offset(progressKnobOffset)
                        }
                    }

                    VStack(spacing: 14) {
                        Text(store.mode.title)
                            .font(.system(.title3, weight: .medium))
                            .foregroundStyle(theme.foreground)
                            .accessibilityAddTraits(.isHeader)

                        Text(formattedRemaining)
                            .font(.system(size: countdownSize, weight: .medium))
                            .monospacedDigit()
                            .minimumScaleFactor(0.42)
                            .lineLimit(1)
                            .foregroundStyle(theme.foreground)
                            .accessibilityLabel("Time remaining")
                            .accessibilityValue(accessibleRemaining)

                        SessionProgressView(
                            position: store.cyclePosition,
                            total: max(store.settings.sessionsBeforeLongBreak, 1),
                            foreground: theme.foreground
                        )

                        if showsDurationPresets {
                            FocusDurationPresetsView(settings: $store.settings, foreground: theme.foreground, accent: theme.accent)
                                .padding(.top, 4)
                                .transition(.opacity.combined(with: .scale(scale: 0.96)))
                        }
                    }
                }
                .accessibilityElement(children: .contain)

                Group {
                    if #available(iOS 26.0, *) {
                        Button(action: store.toggleRunning) {
                            playButtonLabel
                        }
                        .buttonStyle(.glass)
                        .buttonBorderShape(.circle)
                    } else {
                        Button(action: store.toggleRunning) {
                            playButtonLabel
                                .background(.ultraThinMaterial, in: Circle())
                        }
                    }
                }
                .padding(.top, 28)
                .accessibilityLabel(store.isRunning ? "Pause timer" : "Start timer")

                Spacer(minLength: 30)
            }

            VStack {
                if let completionNotice = store.completionNotice {
                    Label(completionNotice, systemImage: "checkmark.circle.fill")
                        .font(.system(.subheadline, weight: .semibold))
                        .foregroundStyle(theme.foreground)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .solemGlassEffect(in: Capsule(), fallback: .regularMaterial)
                        .padding(.top, 76)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .animation(
                reduceMotion ? .linear(duration: 0.01) : .spring(response: 0.42, dampingFraction: 0.82),
                value: store.completionNotice
            )
        }
        .alert("Reset current session?", isPresented: $isShowingResetConfirmation) {
            Button("Reset", role: .destructive) {
                store.reset()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The countdown will return to its full duration.")
        }
        .sheet(isPresented: $isShowingSettings) {
            NavigationStack {
                SettingsView()
                    .environmentObject(store)
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.hidden)
        }
        .onChange(of: scenePhase) { _, newPhase in
            switch newPhase {
            case .active:
                store.refreshFromClock()
            case .inactive, .background:
                store.persistNow()
            @unknown default:
                break
            }
        }
    }

    private var topBar: some View {
        HStack {
            SolemGlassCircleButton {
                isShowingSettings = true
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 21, weight: .medium))
                    .foregroundStyle(theme.foreground)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Settings")

            Spacer()

            Menu {
                Button("Reset current session", systemImage: "arrow.counterclockwise") {
                    isShowingResetConfirmation = true
                }
                Button("Skip to next session", systemImage: "forward.end") {
                    store.skipToNextSession()
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 21, weight: .semibold))
                    .foregroundStyle(theme.foreground)
                    .frame(width: 44, height: 44)
                    .solemGlassEffect(in: Circle(), interactive: true)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Timer actions")
        }
    }

    private var playButtonLabel: some View {
        Image(systemName: store.isRunning ? "pause.fill" : "play.fill")
            .font(.system(size: 34, weight: .semibold))
            .foregroundStyle(theme.foreground)
            .frame(width: 88, height: 88)
    }

    private var sessionProgress: Double {
        let total = max(store.mode.duration(using: store.settings), 1)
        return min(max(1 - store.remaining / total, 0), 1)
    }

    private var progressKnobOffset: CGSize {
        let angle = -Double.pi / 2 + sessionProgress * 2 * Double.pi
        let radius: Double = 139
        return CGSize(width: cos(angle) * radius, height: sin(angle) * radius)
    }

    private var showsDurationPresets: Bool {
        store.mode == .focus && !store.hasStarted && !store.isRunning
    }

    private var usesAccessibilityTextSize: Bool {
        switch dynamicTypeSize {
        case .accessibility1, .accessibility2, .accessibility3, .accessibility4, .accessibility5:
            return true
        default:
            return false
        }
    }

    private var showsProgressRing: Bool {
        !usesAccessibilityTextSize
    }

    private var formattedRemaining: String {
        let totalSeconds = max(Int(store.remaining.rounded(.up)), 0)
        return String(format: "%02d:%02d", totalSeconds / 60, totalSeconds % 60)
    }

    private var accessibleRemaining: String {
        let totalSeconds = max(Int(store.remaining.rounded(.up)), 0)
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        if seconds == 0 {
            return "\(minutes) minutes"
        }
        return "\(minutes) minutes \(seconds) seconds"
    }
}

private struct HomeChipPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

private struct FocusDurationPresetsView: View {
    @Binding var settings: PomodoroSettings
    let foreground: Color
    let accent: Color

    private let presets = [15, 25, 45, 60]

    var body: some View {
        HStack(spacing: 9) {
            ForEach(presets, id: \.self) { preset in
                let isSelected = settings.focusMinutes == preset

                Button {
                    settings.focusMinutes = preset
                } label: {
                    Text("\(preset)")
                        .font(.system(.subheadline, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(isSelected ? .white : foreground.opacity(0.72))
                        .frame(width: 44, height: 32)
                        .background {
                            Capsule()
                                .fill(isSelected ? accent : foreground.opacity(0.10))
                        }
                        .overlay {
                            Capsule()
                                .stroke(isSelected ? .clear : foreground.opacity(0.08), lineWidth: 1)
                        }
                }
                .buttonStyle(HomeChipPressStyle())
                .accessibilityLabel("Set focus duration to \(preset) minutes")
                .accessibilityAddTraits(isSelected ? [.isSelected] : [])
            }
        }
        .accessibilityElement(children: .contain)
    }
}

private struct SessionProgressView: View {
    let position: Int
    let total: Int
    let foreground: Color

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 7) {
                ForEach(1...total, id: \.self) { index in
                    Circle()
                        .stroke(foreground.opacity(0.44), lineWidth: 1.3)
                        .background {
                            Circle()
                                .fill(index <= position ? foreground : .clear)
                        }
                        .frame(width: index == position ? 11 : 8, height: index == position ? 11 : 8)
                }
            }
            .frame(height: 14)
            .accessibilityHidden(true)

            Text("\(position) / \(total)")
                .font(.system(.subheadline, weight: .medium))
                .foregroundStyle(foreground.opacity(0.72))
                .minimumScaleFactor(0.75)
                .lineLimit(1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Focus session \(position) of \(total)")
    }
}
