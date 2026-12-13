import SwiftUI

struct TimerHomeView: View {
    @EnvironmentObject private var store: TimerStore
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isShowingSettings = false
    @State private var breathingInterval: DateInterval?
    @State private var sharedSession: FocusSession?
    @State private var preferredBadge: FocusBadge?
    @Namespace private var focusActions
    @State private var exitPrompt: FocusExitPrompt?
    @State private var isEditingFocus = false
    @State private var focusMinutes = 25
    @State private var dragOrigin: Int?
    @State private var rulerOffset: CGFloat = 0
    @GestureState private var isDraggingCountdown = false
    @GestureState private var isDraggingRuler = false
    private let tickSpacing: CGFloat = 10

    private var theme: SolemTheme { store.effectiveTheme }

    var body: some View {
        ZStack {
            MetalThemeBackground(
                theme: theme,
                reduceMotion: reduceMotion,
                isAnimating: scenePhase == .active && !isShowingSettings && sharedSession == nil && breathingInterval == nil
            )
            .ignoresSafeArea()
            .accessibilityHidden(true)

            if let breathingInterval, store.mode != .focus && store.isRunning {
                BreakBreathingView(theme: theme, interval: breathingInterval) {
                    self.breathingInterval = nil
                }
                .transition(.opacity)
            } else if store.completedSession == nil {
                timerFace
            }
        }
        .overlay(alignment: .bottom) {
            if store.mode != .focus, store.isRunning, breathingInterval == nil,
               BreakBreathingView.duration(within: store.remaining) > 0 {
                Button {
                    store.refreshFromClock()
                    let duration = BreakBreathingView.duration(within: store.remaining)
                    guard store.mode != .focus, store.isRunning, duration > 0 else { return }
                    breathingInterval = DateInterval(start: .now, duration: duration)
                } label: {
                    Label("Breathe", systemImage: "wind")
                        .font(.headline)
                }
                .timerButtonStyle(theme: theme)
                .controlSize(.large)
                .accessibilityHint("Follow a breathing exercise for up to a minute while your break continues.")
                .padding(.bottom, 24)
            }
        }
        .overlay(alignment: .topLeading) {
            if store.mode != .focus, breathingInterval == nil, let last = store.history.sessions.last {
                Button {
                    preferredBadge = nil
                    sharedSession = last
                } label: {
                    Image(systemName: "square.and.arrow.up")
                        .font(.title3.weight(.medium))
                        .frame(width: 30, height: 30)
                }
                .accessibilityLabel("Share focus")
                .timerButtonStyle(shape: .circle, theme: theme)
                .controlSize(.large)
                .padding(.leading, 22)
                .padding(.top, 10)
            }
        }
        .overlay(alignment: .topTrailing) {
            if !isEditingFocus && store.completedSession == nil && breathingInterval == nil {
                Button {
                    isShowingSettings = true
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.title3.weight(.medium))
                        .frame(width: 30, height: 30)
                        .contentShape(Rectangle())
                }
                .foregroundStyle(theme.foreground)
                .timerButtonStyle(shape: .circle, theme: theme)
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
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: breathingInterval)
        .onChange(of: store.mode) {
            exitPrompt = nil
            breathingInterval = nil
        }
        .onChange(of: store.completedSession?.id) {
            if store.completedSession != nil { exitPrompt = nil }
        }
        .onChange(of: isDraggingCountdown || isDraggingRuler) { _, isDragging in
            if !isDragging { snap() }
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
        .onChange(of: scenePhase, initial: true) { _, newPhase in
            store.updateSceneActivity(isActive: newPhase == .active)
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
            if let status {
                Text(status)
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .shadow(color: .black.opacity(theme.isDark ? 0.3 : 0), radius: 3, y: 1)
                    .padding(.horizontal, 16)
                    .background {
                        if theme.needsTimerContrast {
                            Capsule().fill(.regularMaterial)
                                .padding(.vertical, -6)
                                .environment(\.colorScheme, theme.isDark ? .dark : .light)
                        }
                    }
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .frame(height: center - width * 0.20 - 22)
                    .frame(maxWidth: .infinity)
            }
            countdown(width: width)
                .position(x: geometry.size.width / 2, y: center)
                .sheet(item: $exitPrompt) { prompt in
                    let available = geometry.size.height - center - width * 0.20
                    FocusExitSheet(prompt: prompt, availableHeight: available)
                        .focusZoom(from: prompt.id, in: focusActions, enabled: !reduceMotion)
                }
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
    }

    private var status: String? {
        if isEditingFocus {
            return focusMinutes == PomodoroSettings.unlimited ? "Unlimited focus" : "Focus duration"
        }
        if let notice = store.completionNotice { return notice }
        if store.countUpStart != nil { return "Unlimited focus" }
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
                    .updating($isDraggingCountdown) { phase, isDragging, _ in
                        if case .second(true, let drag) = phase {
                            isDragging = drag != nil
                        }
                    }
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
                .accessibilityHidden(isEditingFocus)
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
        guard dragOrigin != nil else { return }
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
            .updating($isDraggingRuler) { _, isDragging, _ in isDragging = true }
            .onChanged { scrub($0.translation.width) }
            .onEnded { _ in snap() })
        .accessibilityRepresentation {
            // The first stop is unlimited. The next stop is the shortest timed session.
            let range = PomodoroSettings.focusRange
            let position = Binding<Double>(
                get: { focusMinutes == PomodoroSettings.unlimited ? 0 : Double(focusMinutes - range.lowerBound + 1) },
                set: { value in
                    let stop = Int(value.rounded())
                    focusMinutes = stop == 0 ? PomodoroSettings.unlimited : range.lowerBound + stop - 1
                }
            )
            Slider(value: position, in: 0...Double(range.count), step: 1) {
                Text("Focus duration")
            }
            .accessibilityValue(durationLabel(focusMinutes))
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
            .timerButtonStyle(theme: theme)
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
            .timerButtonStyle(theme: theme)
        } else if store.mode == .focus && store.isRunning {
            giveUpButton
                .timerButtonStyle(theme: theme)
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
            .timerButtonStyle(shape: .circle, theme: theme)
        }
    }

    private var giveUpButton: some View {
        Button {
            store.refreshFromClock()
            if store.mode == .focus && store.isRunning { exitPrompt = .giveUp(for: store) }
        } label: {
            Text("Give Up")
                .font(.body.weight(.semibold))
                .frame(minWidth: 96, minHeight: 44)
                .contentShape(Rectangle())
        }
        .focusSource(.giveUp, in: focusActions)
    }
}
