import SwiftUI

struct TimerHomeView: View {
    @EnvironmentObject private var store: TimerStore
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isShowingSettings = false
    @State private var isConfirmingGiveUp = false
    @State private var isEditingFocus = false
    @State private var focusMinutes = 0.0

    private var theme: SolemTheme { store.settings.theme }

    var body: some View {
        ZStack {
            MetalThemeBackground(
                theme: theme,
                reduceMotion: reduceMotion,
                isAnimating: scenePhase == .active && !isShowingSettings
            )
            .ignoresSafeArea()
            .accessibilityHidden(true)

            GeometryReader { geometry in
                let width = min(geometry.size.width * 0.76, 460)
                let center = (geometry.size.height + geometry.safeAreaInsets.bottom - geometry.safeAreaInsets.top) / 2
                if let status {
                    Text(status)
                        .font(.headline)
                        .multilineTextAlignment(.center)
                        .shadow(color: .black.opacity(theme == .dusk ? 0.3 : 0), radius: 3, y: 1)
                        .padding(.horizontal, 16)
                        .frame(maxHeight: .infinity, alignment: .bottom)
                        .frame(height: center - width * 0.20 - 22)
                        .frame(maxWidth: .infinity)
                }
                countdown(width: width)
                    .position(x: geometry.size.width / 2, y: center)
                let controlTop = center + width * 0.20
                if isEditingFocus {
                    durationEditor
                        .frame(width: width)
                        .position(x: geometry.size.width / 2, y: controlTop + 88)
                } else {
                    controls
                        .position(x: geometry.size.width / 2, y: controlTop + 64)
                }
            }
        }
        .overlay(alignment: .topTrailing) {
            if !isEditingFocus {
                Button {
                    isShowingSettings = true
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.title3.weight(.medium))
                        .frame(width: 30, height: 30)
                        .contentShape(Rectangle())
                }
                .foregroundStyle(theme.foreground)
                .timerButtonStyle(shape: .circle)
                .controlSize(.large)
                .accessibilityLabel("Settings")
                .padding(.trailing, 22)
                .padding(.top, 10)
            }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.18), value: isEditingFocus)
        .foregroundStyle(theme.foreground)
        .alert("Give up this focus session?", isPresented: $isConfirmingGiveUp) {
            Button("No", role: .cancel) {}
            Button("Give Up", role: .destructive, action: store.giveUp)
        } message: {
            Text("The timer will reset. This session won’t count as completed.")
        }
        .onChange(of: store.mode) {
            isConfirmingGiveUp = false
        }
        .sheet(isPresented: $isShowingSettings) {
            NavigationStack {
                SettingsView()
            }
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

    private var status: String? {
        if isEditingFocus { return "Focus duration" }
        if let notice = store.completionNotice { return notice }
        if store.hasStarted && !store.isRunning { return "\(store.mode.title) paused" }
        if store.mode == .focus && !store.hasStarted { return nil }
        return store.mode.title
    }

    private func countdown(width: CGFloat) -> some View {
        let canEdit = store.mode == .focus && !store.hasStarted && !isEditingFocus
        let seconds = isEditingFocus ? Int(focusMinutes) * 60 : max(Int(store.remaining.rounded(.up)), 0)
        return GlassCountdown(seconds: seconds, width: width, theme: theme)
            .accessibilityHidden(canEdit)
            .overlay {
                if canEdit {
                    Button {
                        focusMinutes = Double(store.settings.focusMinutes)
                        isEditingFocus = true
                    } label: {
                        Color.clear.contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Focus duration")
                    .accessibilityValue("\(store.settings.focusMinutes) minutes")
                }
            }
    }

    private var durationEditor: some View {
        let range = PomodoroSettings.focusRange
        let minimum = Double(range.lowerBound)
        let maximum = Double(range.upperBound)
        return VStack(spacing: 18) {
            HStack(spacing: 6) {
                Button {
                    focusMinutes -= 1
                } label: {
                    Image(systemName: "minus")
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .disabled(focusMinutes <= minimum)
                .accessibilityLabel("Subtract one minute")

                Slider(value: $focusMinutes, in: minimum...maximum, step: 1)
                    .tint(theme.foreground)
                    .accessibilityLabel("Focus duration")
                    .accessibilityValue("\(Int(focusMinutes)) minutes")

                Button {
                    focusMinutes += 1
                } label: {
                    Image(systemName: "plus")
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .disabled(focusMinutes >= maximum)
                .accessibilityLabel("Add one minute")
            }
            .buttonStyle(.plain)
            .padding(8)
            .solemGlassEffect(in: Capsule())

            HStack(spacing: 18) {
                Button {
                    isEditingFocus = false
                } label: {
                    Image(systemName: "xmark")
                        .frame(width: 54, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Cancel")
                Button {
                    store.settings.focusMinutes = Int(focusMinutes)
                    isEditingFocus = false
                } label: {
                    Image(systemName: "checkmark")
                        .frame(width: 54, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Save duration")
            }
            .font(.title2.weight(.semibold))
            .timerButtonStyle()
        }
        .accessibilityAction(.escape) { isEditingFocus = false }
    }

    @ViewBuilder
    private var controls: some View {
        if store.mode == .focus && store.isRunning {
            Button {
                isConfirmingGiveUp = true
            } label: {
                Text("Give Up")
                    .font(.body.weight(.medium))
                    .frame(minWidth: 112, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(theme.foreground.opacity(0.65), lineWidth: 1)
                    .allowsHitTesting(false)
            }
            .buttonStyle(.plain)
        } else {
            HStack(spacing: 18) {
                Button(action: store.toggleRunning) {
                    Image(systemName: store.isRunning ? "pause.fill" : "play.fill")
                        .frame(width: 54, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel(store.isRunning ? "Pause timer" : store.hasStarted ? "Resume timer" : "Start timer")

                if store.mode != .focus && store.hasStarted {
                    Button(action: store.finishBreak) {
                        Image(systemName: "checkmark")
                            .frame(width: 54, height: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("Finish break")
                }
            }
            .font(.title2.weight(.semibold))
            .foregroundStyle(theme.foreground)
            .timerButtonStyle()
        }
    }
}
