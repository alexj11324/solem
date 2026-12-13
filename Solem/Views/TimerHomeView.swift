import SwiftUI

struct TimerHomeView: View {
    @EnvironmentObject private var store: TimerStore
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isShowingSettings = false
    @State private var sharedSession: FocusSession?
    @State private var preferredBadge: FocusBadge?
    @Namespace private var focusActions
    @State private var exitPrompt: FocusExitPrompt?
    @State private var isEditingFocus = false
    @State private var focusMinutes = 25
    @State private var dragOrigin: Int?
    @State private var rulerOffset: CGFloat = 0
    private let tickSpacing: CGFloat = 10

    private var theme: SolemTheme { store.settings.theme }

    var body: some View {
        ZStack {
            MetalThemeBackground(
                theme: theme,
                reduceMotion: reduceMotion,
                isAnimating: scenePhase == .active && !isShowingSettings && sharedSession == nil
            )
            .ignoresSafeArea()
            .accessibilityHidden(true)

            if store.completedSession == nil {
                timerFace
            }
        }
        .overlay(alignment: .bottom) {
            if store.completedSession == nil, store.mode != .focus, let last = store.history.sessions.last {
                Button {
                    preferredBadge = nil
                    sharedSession = last
                } label: {
                    if let badge = store.awards.badges(for: last).first {
                        Label(badge.title, systemImage: "trophy")
                    } else {
                        Label("Share focus", systemImage: "square.and.arrow.up")
                    }
                }
                .font(.subheadline.weight(.medium))
                .timerButtonStyle()
                .controlSize(.large)
                .padding(.bottom, 24)
            }
        }
        .overlay(alignment: .topTrailing) {
            if !isEditingFocus && store.completedSession == nil {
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
        .overlay {
            if let session = store.completedSession {
                FocusCompletionView(session: session, history: store.history) { badge in
                    preferredBadge = badge
                    sharedSession = session
                }
                .id(session.id)
                .transition(.opacity)
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.28), value: store.completedSession?.id)
        .sheet(item: $exitPrompt) { prompt in
            FocusExitSheet(prompt: prompt)
                .focusZoom(from: prompt, in: focusActions, enabled: !reduceMotion)
        }
        .onChange(of: store.mode) {
            exitPrompt = nil
        }
        .sheet(isPresented: $isShowingSettings) {
            NavigationStack {
                SettingsView()
            }
        }
        .sheet(item: $sharedSession) { session in
            FocusShareView(session: session, history: store.history,
                           badges: store.awards.badges(for: session), preferred: preferredBadge)
        }
        .onOpenURL { url in
            sharedSession = nil
            isShowingSettings = false
            isEditingFocus = false
            store.openTimerURL(url)
        }
        .onChange(of: scenePhase) { _, newPhase in
            switch newPhase {
            case .active:
                store.didBecomeActive()
            case .inactive, .background:
                store.persistNow()
            @unknown default:
                break
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            // An idle timer has no ticks to refresh daily streaks and limited editions at midnight.
            store.objectWillChange.send()
        }
    }

    private var timerFace: some View {
        GeometryReader { geometry in
            let width = min(geometry.size.width * 0.76, 460)
            let center = (geometry.size.height + geometry.safeAreaInsets.bottom - geometry.safeAreaInsets.top) / 2
            let clearance = geometry.size.height - center - width * 0.20
            let lift = exitPrompt == nil ? 0 : max(0, FocusExitSheet.height + 34 - clearance)
            if let status {
                Text(status)
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .shadow(color: .black.opacity(theme.isDark ? 0.3 : 0), radius: 3, y: 1)
                    .padding(.horizontal, 16)
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .frame(height: center - width * 0.20 - 22)
                    .frame(maxWidth: .infinity)
                    .offset(y: -lift)
            }
            countdown(width: width)
                .position(x: geometry.size.width / 2, y: center - lift)
            let controlTop = center + width * 0.20
            if isEditingFocus {
                durationEditor
                    .frame(width: width)
                    .position(x: geometry.size.width / 2, y: controlTop + 98)
            } else {
                controls
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(theme.foreground)
                    .position(x: geometry.size.width / 2, y: controlTop + 64)
            }
        }
        .animation(reduceMotion ? nil : .smooth(duration: 0.3), value: exitPrompt)
    }

    private var status: String? {
        if isEditingFocus {
            return focusMinutes == PomodoroSettings.unlimited ? "Unlimited focus" : "Focus duration"
        }
        if store.countUpStart != nil { return "Unlimited focus" }
        if let notice = store.completionNotice { return notice }
        if store.hasStarted && !store.isRunning { return "\(store.mode.title) paused" }
        if store.mode == .focus && !store.hasStarted { return nil }
        return store.mode.title
    }

    @ViewBuilder
    private func countdown(width: CGFloat) -> some View {
        if let start = store.countUpStart {
            TimelineView(.periodic(from: start, by: 1)) { context in
                GlassCountdown(seconds: max(0, Int(context.date.timeIntervalSince(start))),
                               isElapsed: true, width: width, theme: theme)
            }
        } else if store.mode == .focus && !store.hasStarted {
            let minutes = isEditingFocus ? focusMinutes : store.settings.focusMinutes
            GlassCountdown(seconds: minutes * 60, isUnlimited: minutes == PomodoroSettings.unlimited,
                           width: width, theme: theme)
                .contentShape(Rectangle())
                .onTapGesture { beginEditing() }
                .gesture(LongPressGesture(minimumDuration: 0.3)
                    .sequenced(before: DragGesture(minimumDistance: 0))
                    .onChanged { phase in
                        if case .second(true, let drag) = phase {
                            beginEditing()
                            if let drag { scrub(drag.translation.width) }
                        }
                    }
                    .onEnded { _ in snap() })
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel("Focus duration")
                .accessibilityValue(durationLabel(minutes))
                .accessibilityAction { beginEditing() }
        } else {
            GlassCountdown(seconds: max(Int(store.remaining.rounded(.up)), 0),
                           remainingFraction: store.remainingFraction, width: width, theme: theme)
        }
    }

    private func beginEditing() {
        guard !isEditingFocus else { return }
        focusMinutes = store.settings.focusMinutes
        dragOrigin = nil
        rulerOffset = 0
        isEditingFocus = true
    }

    private func durationLabel(_ minutes: Int) -> String {
        minutes == PomodoroSettings.unlimited ? "Unlimited" : "\(minutes) minutes"
    }

    private func scrub(_ translation: CGFloat) {
        let origin = dragOrigin ?? focusMinutes
        dragOrigin = origin
        let position = min(CGFloat(PomodoroSettings.focusRange.upperBound),
                           max(0, CGFloat(origin) - translation / tickSpacing))
        let minimum = CGFloat(PomodoroSettings.focusRange.lowerBound)
        focusMinutes = position < minimum / 2 ? PomodoroSettings.unlimited : Int(max(minimum, position.rounded()))
        rulerOffset = (CGFloat(focusMinutes) - position) * tickSpacing
    }

    private func snap() {
        dragOrigin = nil
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.12)) { rulerOffset = 0 }
    }

    private func step(_ delta: Int) {
        focusMinutes = PomodoroSettings.adjustedFocus(focusMinutes, by: delta)
    }

    private var minuteRuler: some View {
        Canvas { context, size in
            let center = size.width / 2
            let ticks = Int(ceil(center / tickSpacing)) + 3
            let lower = max(0, focusMinutes - ticks)
            let upper = min(PomodoroSettings.focusRange.upperBound, focusMinutes + ticks)
            for minute in lower...upper {
                if minute > 0 && minute < PomodoroSettings.focusRange.lowerBound { continue }
                let x = center + CGFloat(minute - focusMinutes) * tickSpacing + rulerOffset
                let major = minute.isMultiple(of: 5)
                let rect = CGRect(x: x - 0.75, y: 6, width: 1.5, height: major ? 20 : 10)
                context.fill(Path(roundedRect: rect, cornerRadius: 0.75),
                             with: .color(theme.foreground.opacity(major ? 0.72 : 0.4)))
                if major {
                    let label = minute == PomodoroSettings.unlimited ? "∞" : String(minute)
                    let text = Text(label).font(.system(size: minute == 0 ? 19 : 13, weight: .medium))
                        .foregroundColor(theme.foreground)
                    context.draw(text, at: CGPoint(x: x, y: 40))
                }
            }
            let pointer = CGRect(x: center - 1.75, y: 2, width: 3.5, height: 27)
            context.fill(Path(roundedRect: pointer, cornerRadius: 2), with: .color(theme.foreground))
        }
        .frame(height: 52)
        .mask(LinearGradient(colors: [.clear, .black, .black, .black, .black, .black, .clear],
                             startPoint: .leading, endPoint: .trailing))
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 0)
            .onChanged { scrub($0.translation.width) }
            .onEnded { _ in snap() })
        .accessibilityElement()
        .accessibilityLabel("Focus duration")
        .accessibilityValue(durationLabel(focusMinutes))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: step(1)
            case .decrement: step(-1)
            @unknown default: break
            }
        }
    }

    private var durationEditor: some View {
        VStack(spacing: 18) {
            HStack(spacing: 2) {
                Button {
                    step(-1)
                } label: {
                    Image(systemName: "minus")
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .disabled(focusMinutes == PomodoroSettings.unlimited)
                .accessibilityLabel(focusMinutes == PomodoroSettings.focusRange.lowerBound
                                    ? "Unlimited focus" : "Subtract one minute")

                minuteRuler

                Button {
                    step(1)
                } label: {
                    Image(systemName: "plus")
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .disabled(focusMinutes >= PomodoroSettings.focusRange.upperBound)
                .accessibilityLabel(focusMinutes == PomodoroSettings.unlimited
                                    ? "Set five minutes" : "Add one minute")
            }
            .buttonStyle(.plain)
            .padding(8)
            .solemGlassEffect(in: Capsule())
            .sensoryFeedback(.selection, trigger: focusMinutes) { _, _ in store.settings.soundAndHaptics }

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
                    store.settings.focusMinutes = focusMinutes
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
        if store.countUpStart != nil {
            HStack(spacing: 18) {
                giveUpButton
                Button {
                    if !store.finishCountUp() { exitPrompt = .minimum }
                } label: {
                    Image(systemName: "checkmark")
                        .frame(width: 54, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Complete focus")
                .focusSource(.minimum, in: focusActions)
            }
            .timerButtonStyle()
        } else if store.mode == .focus && store.isRunning {
            giveUpButton
                .timerButtonStyle()
        } else {
            HStack(spacing: 18) {
                Button(action: store.toggleRunning) {
                    Image(systemName: store.isRunning ? "pause.fill" : "play.fill")
                        .frame(width: 44, height: 44)
                        .contentShape(Circle())
                }
                .accessibilityLabel(store.isRunning ? "Pause timer" : store.hasStarted ? "Resume timer" : "Start timer")

                if store.mode != .focus && store.hasStarted {
                    Button(action: store.finishBreak) {
                        Image(systemName: "checkmark")
                            .frame(width: 44, height: 44)
                            .contentShape(Circle())
                    }
                    .accessibilityLabel("Finish break")
                }
            }
            .timerButtonStyle(shape: .circle)
        }
    }

    private var giveUpButton: some View {
        Button {
            store.refreshFromClock()
            if store.mode == .focus && store.isRunning { exitPrompt = .giveUp }
        } label: {
            Text("Give Up")
                .font(.body.weight(.semibold))
                .frame(minWidth: 96, minHeight: 44)
                .contentShape(Rectangle())
        }
        .focusSource(.giveUp, in: focusActions)
    }
}
