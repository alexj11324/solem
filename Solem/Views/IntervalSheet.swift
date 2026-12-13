import SwiftUI

private func intervalClock(_ seconds: TimeInterval) -> String {
    Duration.seconds(max(0, Int(ceil(seconds)))).formatted(.time(pattern: .minuteSecond(padMinuteToLength: 2)))
}

struct IntervalProgress: View {
    let plan: IntervalPlan
    let seconds: TimeInterval

    var body: some View {
        Text("Step \(plan.currentIndex + 1) of \(plan.phases.count) · \(intervalClock(seconds)) left in session")
            .font(.subheadline.weight(.medium))
            .monospacedDigit()
            .accessibilityLabel("Step \(plan.currentIndex + 1) of \(plan.phases.count), session time remaining")
            .accessibilityValue(Duration.seconds(Int(ceil(seconds))).formatted(.units(allowed: [.hours, .minutes, .seconds])))
            .accessibilityAddTraits(.updatesFrequently)
    }
}

struct IntervalSheet: View {
    enum Context: Identifiable, Hashable {
        // A nil duration uses the actual time left on a running timer.
        case setup(minutes: Int?)
        case active

        var id: Self { self }
    }

    @EnvironmentObject private var store: TimerStore
    @EnvironmentObject private var pro: ProStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var preset = IntervalPreset.pomodoro
    @State private var proposedMinutes: Int?
    @State private var showingPricing = false
    @State private var confirmingStop = false

    let context: Context
    let onStarted: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    switch context {
                    case .setup(let minutes):
                        setup(minutes: proposedMinutes ?? minutes)
                    case .active:
                        if let plan = store.intervalPlan { controls(for: plan) }
                    }
                }
                .frame(maxWidth: 460)
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
            .navigationTitle("Intervals")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                }
            }
        }
        .foregroundStyle(Color(uiColor: .label))
        .tint(.primary)
        .presentationDetents(typeSize > .xLarge ? [.large] : [.height(context == .active ? 392 : 464), .large])
        .presentationDragIndicator(.visible)
        .fullScreenCover(isPresented: $showingPricing) {
            PricingView(catalogRevision: ContentCatalog.current?.revision)
        }
    }

    @ViewBuilder
    private func setup(minutes: Int?) -> some View {
        // Starting a plan ends preview eligibility before the sheet finishes dismissing.
        let plan = store.intervalPlan ?? store.intervalPreview(preset, focusMinutes: minutes)
        Picker("Interval length", selection: $preset) {
            ForEach(IntervalPreset.allCases) { option in
                Text("\(option.title) · \(option.minimumMinutes)m+").tag(option)
            }
        }
        .pickerStyle(.segmented)

        if let preview = plan ?? IntervalPlan(preset: preset, duration: TimeInterval(preset.minimumMinutes * 60)) {
            summary(preview, isExample: plan == nil, isRunningTimer: minutes == nil)
            IntervalTimeline(plan: preview)
            let count = preview.phases.count / 2
            let breaks = count == 1 ? "1 break" : "\(count) breaks"
            Text("Solem switches automatically between \(count + 1) focus periods and \(breaks). They count as one session.")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }

        Group {
            if plan == nil {
                minimumNotice(minutes: minutes)
            } else {
                Text(minutes == nil ? "Your remaining time stays the same." : "This won’t change your usual timer.")
                    .foregroundStyle(.primary.opacity(0.8))
                    .frame(minHeight: 44)
            }
        }
        .font(.subheadline)

        if store.canUse(.intervals) {
            Button {
                guard store.startIntervals(preset, focusMinutes: minutes) else { return }
                onStarted()
                dismiss()
            } label: {
                Label("Start Intervals", systemImage: "play.fill")
            }
            .buttonStyle(IntervalActionStyle())
            .disabled(plan == nil)
        } else if pro.isConfigured {
            Button {
                showingPricing = true
            } label: {
                Label("View Solem Pro", systemImage: "sun.max.fill")
            }
            .buttonStyle(IntervalActionStyle())
        } else {
            Text("Solem Pro plans are unavailable in this build.")
                .multilineTextAlignment(.center)
                .frame(minHeight: 52)
        }
    }

    private func summary(_ plan: IntervalPlan, isExample: Bool, isRunningTimer: Bool) -> some View {
        let total = plan.phases.reduce(0) { $0 + $1.duration }
        let focus = plan.phases.filter { $0.mode == .focus }.reduce(0) { $0 + $1.duration }
        let breaks = plan.phases.count == 3 ? "break" : "breaks"
        let live = isRunningTimer && !isExample
        let title = isExample ? "preview" : live ? "left" : "total"
        let totalTime = live ? intervalClock(total) : duration(total)
        let focusTime = live ? intervalClock(focus) : duration(focus)
        return VStack(spacing: 6) {
            Text("\(totalTime) \(title)")
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
            Text("\(focusTime) focus · \(duration(total - focus)) \(breaks)")
                .foregroundStyle(.primary.opacity(0.8))
        }
        .monospacedDigit()
        .multilineTextAlignment(.center)
    }

    private func duration(_ seconds: TimeInterval) -> String {
        let value = Int(ceil(seconds))
        return value.isMultiple(of: 60) ? "\(value / 60) min" : intervalClock(seconds)
    }

    @ViewBuilder
    private func minimumNotice(minutes: Int?) -> some View {
        let minimum = preset.minimumMinutes
        if let minutes {
            HStack(spacing: 12) {
                Text("\(minutes) min selected")
                Button { proposedMinutes = minimum } label: {
                    Text("Use \(minimum) min")
                        .fontWeight(.semibold)
                        .frame(minHeight: 30)
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
                .accessibilityLabel("Use \(minimum) minutes for this session")
            }
            .frame(minHeight: 44)
        } else {
            Text("\(preset.title) needs at least \(minimum) minutes left on the timer.")
                .multilineTextAlignment(.center)
                .frame(minHeight: 44)
        }
    }

    @ViewBuilder
    private func controls(for plan: IntervalPlan) -> some View {
        VStack(spacing: 6) {
            Text("\(plan.preset.title) · Step \(plan.currentIndex + 1) of \(plan.phases.count)")
                .font(.subheadline)
                .foregroundStyle(.primary.opacity(0.8))
            Text(store.isRunning ? store.mode.title : "\(store.mode.title) paused")
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
            Text("\(intervalClock(store.remaining)) left · \(intervalClock(store.totalRemaining)) left in session")
                .font(.subheadline)
                .monospacedDigit()
        }
        VStack(spacing: 8) {
            IntervalTimeline(plan: plan, isActive: true)
            Text(plan.canSkip ? "Skipping rearranges the time left in this session." : "This is the last focus period.")
                .font(.footnote)
                .foregroundStyle(.primary.opacity(0.8))
                .multilineTextAlignment(.center)
        }
        HStack(spacing: 12) {
            Button(store.isRunning ? "Pause" : "Resume", action: store.toggleRunning)
                .buttonStyle(IntervalActionStyle())
            if plan.canSkip {
                Button(plan.current.mode == .focus ? "Skip Focus" : "Skip Break") {
                    store.skipInterval()
                    dismiss()
                }
                .buttonStyle(IntervalActionStyle(secondary: true))
            }
        }
        Button(role: .destructive) { confirmingStop = true } label: {
            Text("Stop Intervals")
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .confirmationDialog("Stop Intervals?", isPresented: $confirmingStop, titleVisibility: .visible) {
            Button("Stop Intervals", role: .destructive) {
                store.stopIntervals()
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("You’ll keep all the time left on your timer as one continuous focus period.")
        }
    }
}

private struct IntervalTimeline: View {
    let plan: IntervalPlan
    var isActive = false

    var body: some View {
        GeometryReader { proxy in
            let count = plan.phases.filter { $0.mode == .focus }.count
            let gap: CGFloat = plan.phases.count > 9 ? 2 : 4
            // Leave room for seconds on a partially completed step after a skip.
            let widths: [CGFloat] = plan.phases.map { phase in
                if !Int(ceil(phase.duration)).isMultiple(of: 60) { return 40 }
                return phase.mode == .focus || plan.preset.breakMinutes > 9 ? 28 : 22
            }
            let minimum = widths.reduce(0, +) + CGFloat(widths.count - 1) * gap
            let extra = max(0, proxy.size.width - minimum) / CGFloat(count)
            ScrollViewReader { reader in
                ScrollView(.horizontal) {
                    HStack(spacing: gap) {
                        ForEach(plan.phases.indices, id: \.self) { index in
                            let phase = plan.phases[index]
                            cell(phase, index: index)
                                .frame(width: widths[index] + (phase.mode == .focus ? extra : 0))
                                .id(index)
                        }
                    }
                }
                .scrollIndicators(.hidden)
                .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
                .onChange(of: plan.currentIndex, initial: true) { _, index in
                    if isActive { reader.scrollTo(index) }
                }
            }
        }
        .frame(height: 60)
    }

    private func cell(_ phase: IntervalPlan.Phase, index: Int) -> some View {
        let focus = phase.mode == .focus
        let current = isActive && index == plan.currentIndex
        let past = isActive && index < plan.currentIndex
        let seconds = Int(ceil(phase.duration))
        let length = seconds.isMultiple(of: 60) ? "\(seconds / 60)m" : intervalClock(phase.duration)
        return VStack(spacing: 7) {
            Image(systemName: focus ? "target" : "cup.and.saucer.fill")
                .font(.body.weight(.medium))
                .frame(maxWidth: .infinity, minHeight: 32)
                .foregroundStyle(current ? Color(uiColor: .systemBackground) : Color(uiColor: .label))
                .background(current ? Color.primary : Color.primary.opacity(focus ? 0.1 : 0), in: Capsule())
            Text(length)
                .font(.footnote.weight(current ? .bold : .regular))
                .monospacedDigit()
                .fixedSize()
        }
        .opacity(past ? 0.4 : 1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(focus ? "Focus" : "Break")
        .accessibilityValue(Duration.seconds(seconds).formatted(.units(allowed: [.minutes, .seconds])))
        .accessibilityAddTraits(current ? .isSelected : [])
    }
}

private struct IntervalActionStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    var secondary = false

    func makeBody(configuration: Configuration) -> some View {
        let muted = secondary || !enabled
        configuration.label
            .font(.headline)
            .foregroundStyle(Color(uiColor: muted ? .label : .systemBackground).opacity(enabled ? 1 : 0.72))
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(Color(uiColor: muted ? .secondarySystemFill : .label), in: Capsule())
            .contentShape(Capsule())
            .opacity(configuration.isPressed ? 0.65 : 1)
    }
}
