import SwiftUI
import UIKit

struct TimerHomeView: View {
    @EnvironmentObject private var store: TimerStore
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isShowingSettings = false
    @State private var tagSheet: FocusTagSheet.Target?
    @State private var sharedSession: FocusSession?
    @State private var preferredBadge: FocusBadge?
    @Namespace private var focusActions
    @State private var exitPrompt: FocusExitPrompt?
    @State private var intervalSheet: IntervalSheet.Context?
    @State private var isEditingFocus = false
    @State private var rulerPosition: CGFloat = 25
    @State private var dragOrigin: Int?
    @GestureState private var isDraggingCountdown = false

    private var theme: SolemTheme { store.effectiveTheme }
    private var focusMinutes: Int { FocusRulerScrollView.minutes(at: rulerPosition) }
    private var intervalProgress: IntervalProgress? {
        store.intervalPlan.map { IntervalProgress(plan: $0, seconds: store.totalRemaining) }
    }

    var body: some View {
        ZStack {
            // Keep the last rendered frame available when a break ends.
            MetalThemeBackground(
                theme: theme,
                reduceMotion: reduceMotion,
                isAnimating: store.mode == .focus && scenePhase == .active
                    && !isShowingSettings && sharedSession == nil && intervalSheet == nil && tagSheet == nil
            )
            .ignoresSafeArea()
            .accessibilityHidden(true)

            if store.mode != .focus && store.completedSession == nil {
                let last = store.history.sessions.last
                BreakTimerView(
                    title: status ?? store.mode.title,
                    secondsRemaining: max(0, Int(store.remaining.rounded(.up))),
                    isRunning: store.isRunning,
                    hasStarted: store.hasStarted,
                    intervalProgress: intervalProgress,
                    onIntervals: { intervalSheet = .active },
                    onToggle: store.toggleRunning,
                    onSkip: store.finishBreak,
                    onShare: last.map { session in
                        {
                            preferredBadge = nil
                            sharedSession = session
                        }
                    },
                    onSettings: { isShowingSettings = true }
                )
            } else if store.completedSession == nil {
                if #available(iOS 26.0, *) {
                    GlassEffectContainer(spacing: 0) { timerFace }
                } else {
                    timerFace
                }
            }
        }
        .overlay(alignment: .topLeading) {
            if store.mode == .focus, !store.hasStarted, !isEditingFocus, store.completedSession == nil {
                tagButton
                    .controlSize(.large)
                    .padding(.leading, 22)
                    .padding(.top, 10)
            } else if store.mode == .focus, store.hasStarted, store.countUpStart == nil,
               store.intervalPlan != nil || store.remaining >= TimeInterval(IntervalPreset.pomodoro.minimumMinutes * 60) {
                intervalsButton
                    .controlSize(.large)
                    .padding(.leading, 22)
                    .padding(.top, 10)
            }
        }
        .overlay(alignment: .topTrailing) {
            if store.mode == .focus && !isEditingFocus && store.completedSession == nil {
                Button {
                    isShowingSettings = true
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.title3.weight(.medium))
                        .frame(width: 30, height: 30)
                        .contentShape(Rectangle())
                }
                .timerButtonStyle(shape: .circle, theme: theme)
                .controlSize(.large)
                .accessibilityLabel("Settings")
                .padding(.trailing, 22)
                .padding(.top, 10)
            }
        }
        .animation(reduceMotion || store.intervalPlan != nil ? nil : .easeOut(duration: 0.18), value: isEditingFocus)
        .foregroundStyle(theme.timerForeground)
        .overlay {
            if let session = store.completedSession {
                FocusCompletionView(session: session, history: store.history, editTag: {
                    tagSheet = .session(session.id)
                }) { badge in
                    preferredBadge = badge
                    sharedSession = session
                }
                .id(session.id)
                .transition(.opacity)
            }
        }
        // Remove the result before the break's dark appearance can recolor it.
        .animation(reduceMotion || store.mode != .focus ? nil : .easeInOut(duration: 0.28),
                   value: store.completedSession?.id)
        .onChange(of: store.mode) {
            exitPrompt = nil
        }
        .onChange(of: store.completedSession?.id) {
            if store.completedSession != nil {
                exitPrompt = nil
                intervalSheet = nil
            }
        }
        .onChange(of: isDraggingCountdown) { _, isDragging in
            if !isDragging { snap() }
        }
        .sheet(isPresented: $isShowingSettings) {
            NavigationStack {
                SettingsView()
            }
        }
        .sheet(item: $tagSheet) { target in
            FocusTagSheet(target: target)
        }
        .sheet(item: $intervalSheet) { context in
            IntervalSheet(context: context) {
                isEditingFocus = false
            }
        }
        .sheet(item: $sharedSession) { session in
            FocusShareView(session: session, history: store.history,
                           badges: store.awards.badges(for: session), preferred: preferredBadge)
        }
        .onOpenURL { url in
            sharedSession = nil
            tagSheet = nil
            isShowingSettings = false
            intervalSheet = nil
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
                let title = VStack(spacing: 4) {
                    Text(status)
                        .font(.headline)
                    intervalProgress
                }
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16)
                Group {
                    if theme.needsTimerContrast {
                        title.padding(.vertical, 6)
                            .solemGlassEffect(in: Capsule(), theme: theme)
                            .padding(.vertical, -6)
                    } else {
                        title.shadow(color: .black.opacity(theme.isDark ? 0.3 : 0), radius: 3, y: 1)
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
                if focusMinutes != PomodoroSettings.unlimited {
                    intervalsButton
                        .position(x: geometry.size.width / 2, y: controlTop + 212)
                }
            } else {
                controls
                    .font(.title2.weight(.semibold))
                    .position(x: geometry.size.width / 2, y: controlTop + 64)
            }
        }
    }

    private var status: String? {
        if isEditingFocus {
            return focusMinutes == PomodoroSettings.unlimited ? "Unlimited focus" : "Focus duration"
        }
        if store.countUpStart != nil { return "Unlimited focus" }
        if store.hasStarted && !store.isRunning { return "\(store.mode.title) paused" }
        if store.mode == .focus && !store.hasStarted { return nil }
        return store.mode.title
    }

    private var tagButton: some View {
        let tag = store.tag(for: store.selectedTagID)
        return Button {
            tagSheet = .next
        } label: {
            if let tag {
                HStack(spacing: 7) {
                    Image(systemName: "tag")
                    Text(tag.name).lineLimit(1)
                }
                .font(.body.weight(.medium))
                .frame(maxWidth: 160, minHeight: 30)
                .fixedSize(horizontal: true, vertical: false)
                .contentShape(Rectangle())
            } else {
                Image(systemName: "tag")
                    .font(.title3.weight(.medium))
                    .frame(width: 30, height: 30)
                    .contentShape(Rectangle())
            }
        }
        .timerButtonStyle(shape: tag == nil ? .circle : .capsule, theme: theme)
        .accessibilityLabel("Focus tag")
        .accessibilityValue(tag?.name ?? "Untagged")
        .accessibilityIdentifier("focusTag")
    }

    private var intervalsButton: some View {
        let locked = store.intervalPlan == nil && !store.canUse(.intervals)
        return Button {
            intervalSheet = store.intervalPlan == nil
                ? .setup(minutes: isEditingFocus ? focusMinutes : nil)
                : .active
        } label: {
            HStack(spacing: 7) {
                Image(systemName: "timer")
                Text("Focus & break cycles")
                if locked {
                    Text("Pro")
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(theme.timerBackground.opacity(0.26), in: Capsule())
                }
            }
            .font(.body.weight(.medium))
            .frame(minHeight: isEditingFocus ? 44 : 30)
            .contentShape(Rectangle())
        }
        .timerButtonStyle(theme: theme)
        .accessibilityLabel(locked ? "Focus & break cycles, Solem Pro" : "Focus & break cycles")
        .accessibilityIdentifier("intervals")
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
        rulerPosition = CGFloat(store.settings.focusMinutes)
        dragOrigin = nil
        isEditingFocus = true
    }

    private func durationLabel(_ minutes: Int) -> String {
        minutes == PomodoroSettings.unlimited ? "Unlimited" : "\(minutes) minutes"
    }

    private func scrub(_ translation: CGFloat) {
        let origin = dragOrigin ?? focusMinutes
        dragOrigin = origin
        rulerPosition = min(CGFloat(PomodoroSettings.focusRange.upperBound),
                            max(0, CGFloat(origin) - translation / FocusRulerScrollView.tickSpacing))
    }

    private func snap() {
        guard dragOrigin != nil else { return }
        dragOrigin = nil
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.12)) {
            rulerPosition = CGFloat(focusMinutes)
        }
    }

    private func step(_ delta: Int) {
        rulerPosition = CGFloat(PomodoroSettings.adjustedFocus(focusMinutes, by: delta))
    }

    private var minuteRuler: some View {
        Canvas { context, size in
            let tickSpacing = FocusRulerScrollView.tickSpacing
            let ink = theme.timerForeground
            let minorOpacity = theme.needsTimerContrast ? 0.60 : 0.40
            let center = size.width / 2
            let ticks = Int(ceil(center / tickSpacing)) + 3
            let lower = max(0, focusMinutes - ticks)
            let upper = min(PomodoroSettings.focusRange.upperBound, focusMinutes + ticks)
            for minute in lower...upper {
                if minute > 0 && minute < PomodoroSettings.focusRange.lowerBound { continue }
                let x = center + (CGFloat(minute) - rulerPosition) * tickSpacing
                let major = minute.isMultiple(of: 5)
                let rect = CGRect(x: x - 0.75, y: 6, width: 1.5, height: major ? 20 : 10)
                context.fill(Path(roundedRect: rect, cornerRadius: 0.75),
                             with: .color(ink.opacity(major ? 0.82 : minorOpacity)))
                if major {
                    let label = minute == PomodoroSettings.unlimited ? "∞" : String(minute)
                    let text = Text(label).font(.system(size: minute == 0 ? 19 : 13, weight: .medium))
                        .foregroundColor(ink)
                    context.draw(text, at: CGPoint(x: x, y: 40))
                }
            }
            let pointer = CGRect(x: center - 1.75, y: 2, width: 3.5, height: 27)
            context.fill(Path(roundedRect: pointer, cornerRadius: 2), with: .color(ink))
        }
        .frame(height: 52)
        .mask(LinearGradient(colors: [.clear, .black, .black, .black, .black, .black, .clear],
                             startPoint: .leading, endPoint: .trailing))
        .overlay {
            GeometryReader { geometry in
                FocusRulerScrollView(position: $rulerPosition, viewportSize: geometry.size, reduceMotion: reduceMotion)
            }
        }
        .accessibilityRepresentation {
            // The first stop is unlimited. The next stop is the shortest timed session.
            let range = PomodoroSettings.focusRange
            let position = Binding<Double>(
                get: { focusMinutes == PomodoroSettings.unlimited ? 0 : Double(focusMinutes - range.lowerBound + 1) },
                set: { value in
                    let stop = Int(value.rounded())
                    rulerPosition = CGFloat(stop == 0 ? PomodoroSettings.unlimited : range.lowerBound + stop - 1)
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
            .solemGlassEffect(in: Capsule(), theme: theme)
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

private struct FocusRulerScrollView: UIViewRepresentable {
    static let tickSpacing: CGFloat = 10

    @Binding var position: CGFloat
    var viewportSize: CGSize
    var reduceMotion: Bool

    static func minutes(at position: CGFloat) -> Int {
        let range = PomodoroSettings.focusRange
        if position < CGFloat(range.lowerBound) / 2 {
            return PomodoroSettings.unlimited
        }
        return min(range.upperBound, max(range.lowerBound, Int(position.rounded())))
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(position: $position)
    }

    func makeUIView(context: Context) -> UIScrollView {
        let scrollView = UIScrollView()
        scrollView.contentInsetAdjustmentBehavior = .never
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.showsVerticalScrollIndicator = false
        scrollView.scrollsToTop = false
        scrollView.decelerationRate = .fast
        scrollView.semanticContentAttribute = .forceLeftToRight
        scrollView.accessibilityElementsHidden = true
        scrollView.addGestureRecognizer(UITapGestureRecognizer(
            target: context.coordinator, action: #selector(Coordinator.settleAfterTap(_:))
        ))
        scrollView.delegate = context.coordinator
        return scrollView
    }

    func updateUIView(_ scrollView: UIScrollView, context: Context) {
        context.coordinator.update(scrollView, position: $position, viewportSize: viewportSize, reduceMotion: reduceMotion)
    }

    final class Coordinator: NSObject, UIScrollViewDelegate {
        private var position: Binding<CGFloat>
        private var lastPublishedPosition: CGFloat?
        private var isUpdating = false
        private var reduceMotion = false

        init(position: Binding<CGFloat>) {
            self.position = position
        }

        func update(_ scrollView: UIScrollView, position: Binding<CGFloat>, viewportSize: CGSize, reduceMotion: Bool) {
            self.position = position
            self.reduceMotion = reduceMotion
            let requestedPosition = position.wrappedValue
            let contentSize = CGSize(
                width: viewportSize.width + CGFloat(PomodoroSettings.focusRange.upperBound) * FocusRulerScrollView.tickSpacing,
                height: viewportSize.height
            )

            // A scroll update already rendered by SwiftUI must leave UIKit's momentum alone.
            isUpdating = true
            defer { isUpdating = false }
            let allowsBounce = !reduceMotion
            if scrollView.bounces != allowsBounce {
                scrollView.bounces = allowsBounce
            }
            let isResize = scrollView.contentSize != contentSize
            if isResize {
                scrollView.contentSize = contentSize
            }
            let hasNewPosition = requestedPosition != lastPublishedPosition
            if hasNewPosition {
                if #available(iOS 17.4, *), scrollView.isDecelerating {
                    scrollView.stopScrollingAndZooming()
                }
            }
            if hasNewPosition || isResize {
                scrollView.setContentOffset(offset(for: requestedPosition), animated: false)
                lastPublishedPosition = requestedPosition
            }
        }

        func scrollViewDidScroll(_ scrollView: UIScrollView) {
            // A step or countdown scrub can arrive before SwiftUI updates the scroll view.
            guard !isUpdating, position.wrappedValue == lastPublishedPosition else { return }
            let currentPosition = scrollView.contentOffset.x / FocusRulerScrollView.tickSpacing
            guard currentPosition != lastPublishedPosition else { return }
            lastPublishedPosition = currentPosition
            position.wrappedValue = currentPosition
        }

        func scrollViewWillEndDragging(
            _ scrollView: UIScrollView,
            withVelocity velocity: CGPoint,
            targetContentOffset: UnsafeMutablePointer<CGPoint>
        ) {
            let projected = reduceMotion ? scrollView.contentOffset : targetContentOffset.pointee
            targetContentOffset.pointee = snappedOffset(for: projected)
        }

        func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
            if reduceMotion || !decelerate {
                settle(scrollView, animated: !reduceMotion)
            }
        }

        func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
            guard !isUpdating, !scrollView.isTracking else { return }
            settle(scrollView, animated: false)
        }

        @objc func settleAfterTap(_ gesture: UITapGestureRecognizer) {
            // A tap can catch the ruler between ticks without starting a second drag.
            guard let scrollView = gesture.view as? UIScrollView else { return }
            settle(scrollView, animated: !reduceMotion)
        }

        private func settle(_ scrollView: UIScrollView, animated: Bool) {
            let target = snappedOffset(for: scrollView.contentOffset)
            guard target != scrollView.contentOffset else { return }
            scrollView.setContentOffset(target, animated: animated)
        }

        private func snappedOffset(for offset: CGPoint) -> CGPoint {
            let position = offset.x / FocusRulerScrollView.tickSpacing
            return self.offset(for: CGFloat(FocusRulerScrollView.minutes(at: position)))
        }

        private func offset(for position: CGFloat) -> CGPoint {
            CGPoint(x: position * FocusRulerScrollView.tickSpacing, y: 0)
        }
    }
}
