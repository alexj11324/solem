import AudioToolbox
import Combine
import Foundation
import UIKit
import UserNotifications

final class TimerStore: ObservableObject {
    @Published private(set) var mode: TimerMode = .focus
    @Published private(set) var remaining: TimeInterval = TimerMode.focus.duration(using: .defaults)
    @Published private(set) var isRunning = false
    @Published private(set) var hasStarted = false
    @Published private(set) var completedFocusSessions = 0
    @Published private(set) var history = FocusHistory()
    @Published private(set) var awards = FocusAwards(history: FocusHistory(), total: 0)
    @Published private(set) var historyError: String?
    @Published private(set) var completedSession: FocusSession?
    @Published private(set) var selectedTagID: String?
    @Published private var projects: [FocusTag] = []
    @Published private(set) var intervalPlan: IntervalPlan?
    @Published private var hasProAccess: Bool

    @Published var settings: PomodoroSettings {
        didSet {
            saveSettings()
            if !hasStarted && !isRunning {
                remaining = mode.duration(using: settings)
            }
            updateIdleTimer()
            persistNow()
        }
    }

    @Published private(set) var countUpStart: Date?
    private let surfaces = TimerSurfaces()
    private var sessionDuration: TimeInterval?
    // The deadline always belongs to the whole session. Only the in-app clock counts down a phase.
    private var endDate: Date?
    private var focusIntervals: [DateInterval]?
    private var ticker: Timer?
    private var isSceneActive = false
    private let settingsKey = "solem.settings.v1"
    private var archiveLoaded = false
    private let completionNotificationID = "solem.sessionCompletion"
    private var scheduledPhaseCount = 0

    init(hasProAccess: Bool = false) {
        self.hasProAccess = hasProAccess
        settings = Self.loadSettings(key: settingsKey) ?? .defaults
        remaining = mode.duration(using: settings)
        restoreSnapshot()
        if isRunning && countUpStart == nil {
            startTicker()
            tick()
        }
        updateIdleTimer()
        surfaces.publish(display)
    }

    deinit {
        ticker?.invalidate()
        UIApplication.shared.isIdleTimerDisabled = false
    }

    func toggleRunning() {
        guard countUpStart == nil else { return }
        if settings.soundAndHaptics {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        }
        isRunning ? pause() : start()
    }

    // Widget shortcuts apply to this session only. Ignore a stale start link during a session.
    func openTimerURL(_ url: URL) {
        guard url.scheme == "solem", !hasStarted, !isRunning else { return }
        switch url.host {
        case "start" where url.path == "/\(mode.rawValue)":
            toggleRunning()
        case "focus" where mode == .focus:
            guard let minutes = Int(url.lastPathComponent), TimerDisplay.presets.contains(minutes) else { return }
            start(focusMinutes: minutes)
        default:
            return
        }
    }

    private func start(focusMinutes: Int? = nil) {
        let now = Date()
        if mode == .focus { dismissCompletion() }
        if !hasStarted {
            remaining = focusMinutes.map { TimeInterval($0 * 60) } ?? mode.duration(using: settings)
            sessionDuration = remaining
        }
        isRunning = true
        hasStarted = true
        if mode == .focus && remaining == 0 {
            countUpStart = now
        } else {
            endDate = now.addingTimeInterval(totalRemaining)
            startTicker()
        }
        updateSchedule(at: now)
    }

    private func pause() {
        let now = Date()
        let originalDeadline = endDate
        tick(at: now)
        guard isRunning, endDate == originalDeadline else { return }
        if mode == .focus, focusIntervals == nil, let endDate {
            focusIntervals = [DateInterval(start: endDate.addingTimeInterval(-countdownDuration), end: endDate)]
        }
        isRunning = false
        endDate = nil
        ticker?.invalidate()
        ticker = nil
        updateSchedule(at: now)
    }

    var totalRemaining: TimeInterval {
        remaining + (intervalPlan?.remainingAfterCurrent ?? 0)
    }

    private func intervalDuration(focusMinutes: Int?, at date: Date) -> TimeInterval? {
        guard mode == .focus, countUpStart == nil, intervalPlan == nil, completedSession == nil,
              !hasStarted || focusMinutes == nil else { return nil }
        if hasStarted { return endDate?.timeIntervalSince(date) ?? remaining }
        return TimeInterval(focusMinutes ?? settings.focusMinutes) * 60
    }

    func intervalPreview(_ preset: IntervalPreset, focusMinutes: Int? = nil) -> IntervalPlan? {
        guard let duration = intervalDuration(focusMinutes: focusMinutes, at: .now) else { return nil }
        return IntervalPlan(preset: preset, duration: duration)
    }

    @discardableResult
    func startIntervals(_ preset: IntervalPreset, focusMinutes: Int? = nil) -> Bool {
        let now = Date()
        // Recheck the exact time at activation, even if a preview was left open.
        guard canUse(.intervals),
              let duration = intervalDuration(focusMinutes: focusMinutes, at: now),
              let plan = IntervalPlan(preset: preset, duration: duration) else { return false }
        if !hasStarted {
            sessionDuration = duration
            hasStarted = true
            isRunning = true
            endDate = now.addingTimeInterval(duration)
            startTicker()
        }
        if focusIntervals == nil {
            let elapsed = max(0, countdownDuration - duration)
            focusIntervals = elapsed > 0 ? [DateInterval(start: now.addingTimeInterval(-elapsed), end: now)] : []
        }
        intervalPlan = plan
        remaining = plan.current.duration
        updateSchedule(at: now)
        return true
    }

    func skipInterval() {
        guard var plan = intervalPlan, plan.canSkip else { return }
        let now = Date()
        tick(at: now)
        // A tap on a just-expired phase must not skip the next one.
        guard plan == intervalPlan else { return }
        plan.skip(totalRemaining: totalRemaining)
        intervalPlan = plan
        mode = plan.current.mode
        remaining = plan.current.duration
        updateSchedule(at: now)
    }

    func stopIntervals() {
        let now = Date()
        tick(at: now)
        guard intervalPlan != nil else { return }
        remaining = totalRemaining
        intervalPlan = nil
        mode = .focus
        updateSchedule(at: now)
    }

    private func updateSchedule(at now: Date) {
        // Keep elapsed work, then project just the new focus windows through the deadline.
        // This is saved with the timer so even a cold launch can finish without replaying ticks.
        if let intervals = focusIntervals {
            var work = intervals.compactMap { interval -> DateInterval? in
                guard interval.start < now else { return nil }
                return DateInterval(start: interval.start, end: min(now, interval.end))
            }
            if let endDate {
                if let intervalPlan {
                    for phase in intervalPlan.schedule(endingAt: endDate) where phase.mode == .focus {
                        work.append(DateInterval(start: max(now, phase.interval.start), end: phase.interval.end))
                    }
                } else {
                    work.append(DateInterval(start: now, end: endDate))
                }
            }
            focusIntervals = work
        }
        cancelCompletionNotification()
        if endDate != nil { scheduleCompletionNotification() }
        updateIdleTimer()
        persistNow()
    }

    func giveUp() {
        refreshFromClock()
        guard hasStarted, mode == .focus || intervalPlan != nil else { return }
        resetFocus()
    }

    private func resetFocus() {
        intervalPlan = nil
        focusIntervals = nil
        selectedTagID = nil
        mode = .focus
        countUpStart = nil
        ticker?.invalidate()
        ticker = nil
        endDate = nil
        isRunning = false
        hasStarted = false
        cancelCompletionNotification()
        remaining = mode.duration(using: settings)
        updateIdleTimer()
        persistNow()
    }

    func finishCountUp(at date: Date = .now) -> Bool {
        guard countUpStart != nil else { return false }
        return completeSession(.finishedByUser, at: date)
    }

    func finishBreak() {
        if intervalPlan != nil {
            if mode != .focus { skipInterval() }
            return
        }
        refreshFromClock()
        guard mode != .focus, hasStarted else { return }
        completeSession(.finishedByUser)
    }

    func dismissCompletion() {
        completedSession = nil
    }

    var suggestedBreak: TimerMode {
        completedFocusSessions.isMultiple(of: max(settings.sessionsBeforeLongBreak, 1)) ? .longBreak : .shortBreak
    }

    func startSuggestedBreak() {
        guard completedSession != nil, mode == .focus, !hasStarted else { return }
        mode = suggestedBreak
        dismissCompletion()
        start()
    }

    func refreshFromClock() {
        guard isRunning else { return }
        tick()
    }

    func updateSceneActivity(isActive: Bool) {
        isSceneActive = isActive
        if isActive {
            refreshFromClock()
            updateIdleTimer()
            surfaces.syncActivity(display)
        } else {
            updateIdleTimer()
            persistNow()
        }
    }

    @MainActor func useCatalog(_ catalog: ContentCatalog) {
        ContentCatalog.activate(catalog)
        awards = FocusAwards(history: history, total: completedFocusSessions)
        surfaces.publish(display)
    }

    func updateProAccess(_ hasProAccess: Bool) {
        guard self.hasProAccess != hasProAccess else { return }
        self.hasProAccess = hasProAccess
        surfaces.publish(display)
    }

    func canUse(_ feature: CatalogFeature) -> Bool {
        hasProAccess || !ContentCatalog.requiresPro(feature, in: ContentCatalog.current)
    }

    func canUse(_ theme: SolemTheme) -> Bool {
        let requiresPro = theme.catalogEntry(in: ContentCatalog.current)?.isProOnly
            ?? CatalogTheme.defaultRequiresPro(theme.id)
        return hasProAccess || !requiresPro
    }

    var tags: [FocusTag] { FocusTag.builtIns + projects }

    func tag(for id: String?) -> FocusTag? {
        guard let id else { return nil }
        return tags.first { $0.id == id }
    }

    private func canAssignTag(_ id: String?) -> Bool {
        guard let id else { return true }
        guard let tag = tag(for: id), !tag.isArchived else { return false }
        return tag.isBuiltIn || canUse(.projectInsights)
    }

    @discardableResult
    func selectTag(_ id: String?) -> Bool {
        guard archiveLoaded, !hasStarted, completedSession == nil, canAssignTag(id) else { return false }
        selectedTagID = id
        persistNow()
        return true
    }

    @discardableResult
    func assignTag(_ id: String?, to sessionID: Int) -> Bool {
        guard archiveLoaded, canAssignTag(id),
              let index = history.sessions.firstIndex(where: { $0.id == sessionID }) else { return false }
        history.sessions[index].tagID = id
        if completedSession?.id == sessionID { completedSession = history.sessions[index] }
        awards = FocusAwards(history: history, total: completedFocusSessions)
        persistNow()
        return true
    }

    func projectName(_ input: String, excluding id: String? = nil) -> String? {
        let name = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard archiveLoaded, canUse(.projectInsights), (1...40).contains(name.count),
              name.rangeOfCharacter(from: .newlines) == nil,
              name.caseInsensitiveCompare("Untagged") != .orderedSame,
              !tags.contains(where: { $0.id != id && $0.name.caseInsensitiveCompare(name) == .orderedSame })
        else { return nil }
        return name
    }

    @discardableResult
    func createProject(named input: String) -> FocusTag? {
        guard let name = projectName(input) else { return nil }
        let project = FocusTag(id: UUID().uuidString, name: name)
        projects.append(project)
        persistNow()
        return project
    }

    @discardableResult
    func renameProject(_ id: String, to input: String) -> Bool {
        guard let name = projectName(input, excluding: id),
              let index = projects.firstIndex(where: { $0.id == id && !$0.isArchived }) else { return false }
        projects[index].name = name
        persistNow()
        return true
    }

    @discardableResult
    func archiveProject(_ id: String) -> Bool {
        setArchived(true, for: id)
    }

    @discardableResult
    func restoreProject(_ id: String) -> Bool {
        setArchived(false, for: id)
    }

    private func setArchived(_ archived: Bool, for id: String) -> Bool {
        guard archiveLoaded, canUse(.projectInsights),
              let index = projects.firstIndex(where: { $0.id == id && $0.isArchived != archived }) else { return false }
        projects[index].isArchived = archived
        if archived, !hasStarted, selectedTagID == id { selectedTagID = nil }
        persistNow()
        return true
    }

    func projectInsights(at date: Date = .now, calendar: Calendar = .current) -> [ProjectInsight] {
        guard canUse(.projectInsights) else { return [] }
        return ProjectInsight.weekly(history: history, tags: tags, at: date, calendar: calendar)
    }

    var effectiveTheme: SolemTheme {
        // The catalog reserves the default theme as a free fallback.
        canUse(settings.theme) ? settings.theme : PomodoroSettings.defaults.theme
    }

    var autoStartsFocus: Bool {
        canUse(.autoStart) && settings.autoStartFocus && settings.focusMinutes != PomodoroSettings.unlimited
    }

    private var countdownDuration: TimeInterval {
        sessionDuration ?? mode.duration(using: settings)
    }

    private var focusDuration: TimeInterval {
        focusIntervals?.reduce(0) { $0 + $1.duration } ?? countdownDuration
    }

    var remainingFraction: Double? {
        let duration = intervalPlan?.current.duration ?? countdownDuration
        guard hasStarted, countUpStart == nil, duration > 0 else { return nil }
        return min(1, max(0, remaining / duration))
    }

    private var display: TimerDisplay {
        let clock: TimerDisplay.Clock
        if let countUpStart {
            clock = .elapsed(since: countUpStart)
        } else if let endDate {
            clock = .countdown(start: endDate.addingTimeInterval(-countdownDuration), end: endDate)
        } else {
            let seconds = max(0, Int(totalRemaining.rounded(.up)))
            clock = hasStarted ? .paused(seconds: seconds) : .ready(seconds: seconds)
        }
        return TimerDisplay(mode: intervalPlan == nil ? mode : .focus, clock: clock, theme: effectiveTheme,
                            catalogRevision: ContentCatalog.current?.revision,
                            isIntervalSession: intervalPlan == nil ? nil : true)
    }

    func persistNow() {
        let snapshot = TimerSnapshot(
            mode: mode,
            remaining: remaining,
            endDate: endDate,
            countUpStart: countUpStart,
            sessionDuration: hasStarted ? sessionDuration : nil,
            isRunning: isRunning,
            hasStarted: hasStarted,
            completedFocusSessions: completedFocusSessions,
            intervalPlan: intervalPlan,
            focusIntervals: focusIntervals
        )
        if archiveLoaded {
            do {
                try TimerArchive(timer: snapshot, history: history, projects: projects, selectedTagID: selectedTagID).save()
                historyError = nil
            } catch {
                historyError = "Couldn’t save your timer and focus history. Check your device storage."
            }
        }
        surfaces.publish(display)
    }

    private func scheduleCompletionNotification() {
        scheduledPhaseCount = intervalPlan?.phases.count ?? 0
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { [weak self] granted, _ in
            DispatchQueue.main.async {
                guard let self, granted, self.isRunning, let endDate = self.endDate else { return }
                func schedule(_ id: String, at date: Date, title: String, body: String = "") {
                    let interval = date.timeIntervalSinceNow
                    guard interval > 1 else { return }
                    let content = UNMutableNotificationContent()
                    content.title = title
                    content.body = body
                    if self.settings.soundAndHaptics { content.sound = .default }
                    let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
                    center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
                }

                if let plan = self.intervalPlan {
                    // Schedule every boundary now. The app may be suspended for the entire session.
                    for (index, phase) in plan.schedule(endingAt: endDate).enumerated().dropFirst() {
                        let id = "solem.interval.\(plan.currentIndex + index)"
                        let end = phase.interval.end.formatted(date: .omitted, time: .standard)
                        schedule(id, at: phase.interval.start, title: phase.mode.title, body: "Ends at \(end).")
                    }
                }
                if self.mode == .focus || self.intervalPlan != nil {
                    let minutes = Int(self.focusDuration / 60)
                    schedule(self.completionNotificationID, at: endDate, title: "Focus complete",
                             body: "You stayed focused for \(minutes) minutes. Nice work.")
                } else {
                    schedule(self.completionNotificationID, at: endDate,
                             title: self.autoStartsFocus ? "Time to focus" : "Ready to focus?")
                }
            }
        }
    }

    private func cancelCompletionNotification() {
        let intervalIDs = (0..<scheduledPhaseCount).map { "solem.interval.\($0)" }
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: intervalIDs + [completionNotificationID]
        )
        scheduledPhaseCount = 0
    }

    private func updateIdleTimer() {
        UIApplication.shared.isIdleTimerDisabled = isSceneActive && mode == .focus && isRunning
            && settings.keepScreenOnDuringFocus
    }

    private func startTicker() {
        ticker?.invalidate()
        let timer = Timer(timeInterval: 0.2, repeats: true) { [weak self] _ in
            self?.tick()
        }
        RunLoop.main.add(timer, forMode: .common)
        ticker = timer
    }

    private func tick(at now: Date = .now) {
        guard isRunning, let endDate else { return }
        let newRemaining = endDate.timeIntervalSince(now)
        if newRemaining <= 0 {
            completeSession(.timerElapsed)
        } else if var plan = intervalPlan {
            let oldIndex = plan.currentIndex
            plan.advance(toRemaining: newRemaining)
            remaining = newRemaining - plan.remainingAfterCurrent
            if plan.currentIndex != oldIndex {
                intervalPlan = plan
                mode = plan.current.mode
                updateIdleTimer()
                persistNow()
            }
        } else {
            remaining = newRemaining
        }
    }

    private enum SessionEnd { case timerElapsed, finishedByUser, expiredWhileClosed }

    @discardableResult
    private func completeSession(_ reason: SessionEnd, at date: Date = .now) -> Bool {
        // The app can wake after the final deadline while its last visible phase was a break.
        let completedMode = intervalPlan == nil ? mode : .focus
        if completedMode == .focus {
            let end = endDate ?? date
            let duration = countUpStart.map { end.timeIntervalSince($0) } ?? focusDuration
            guard duration >= TimeInterval(PomodoroSettings.minimumFocusMinutes * 60) else {
                // An early count-up can continue. An expired, shorter legacy countdown cannot.
                if countUpStart == nil { resetFocus() }
                return false
            }
            completedFocusSessions += 1
            let session = FocusSession(id: completedFocusSessions, end: end,
                                       duration: duration, theme: effectiveTheme,
                                       focusDay: FocusHistory.day(for: end), focusIntervals: focusIntervals,
                                       tagID: selectedTagID)
            history.sessions.append(session)
            selectedTagID = nil
            awards = FocusAwards(history: history, total: completedFocusSessions)
            completedSession = session
        }
        intervalPlan = nil
        focusIntervals = nil
        countUpStart = nil
        ticker?.invalidate()
        ticker = nil
        endDate = nil
        isRunning = false
        hasStarted = false
        cancelCompletionNotification()

        // Completing a focus session always stops the timer. Only a break the
        // user chose to take can lead to one more timed session.
        let shouldAutoStart = completedMode != .focus && reason == .timerElapsed && autoStartsFocus
        if reason == .timerElapsed || (completedMode == .focus && reason == .finishedByUser) {
            completionFeedback()
        }

        mode = .focus
        remaining = mode.duration(using: settings)
        if shouldAutoStart {
            start()
        } else {
            updateIdleTimer()
            persistNow()
        }
        return true
    }

    private func completionFeedback() {
        guard settings.soundAndHaptics else { return }
        AudioServicesPlaySystemSound(1057)
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }

    private func saveSettings() {
        if let data = try? JSONEncoder().encode(settings) {
            UserDefaults.standard.set(data, forKey: settingsKey)
        }
    }

    private func restoreSnapshot() {
        let archive: TimerArchive?
        do {
            archive = try TimerArchive.load()
            archiveLoaded = true
        } catch {
            historyError = "Couldn’t load your focus history. Reopen Solem before starting another session."
            return
        }
        guard let archive else { return }
        var restoredHistory = archive.history
        var shouldSaveHistory = restoredHistory.recordMissingDays()
        history = restoredHistory
        projects = archive.projects ?? []
        selectedTagID = archive.selectedTagID
        let snapshot = archive.timer
        defer {
            if shouldSaveHistory { persistNow() }
        }

        mode = snapshot.mode
        sessionDuration = snapshot.sessionDuration ?? mode.duration(using: settings)
        completedFocusSessions = max(snapshot.completedFocusSessions, 0)
        awards = FocusAwards(history: history, total: completedFocusSessions)
        hasStarted = snapshot.hasStarted
        isRunning = snapshot.isRunning
        // An already-authorized session can finish while the purchase state is refreshing.
        intervalPlan = snapshot.intervalPlan
        focusIntervals = snapshot.focusIntervals
        scheduledPhaseCount = intervalPlan?.phases.count ?? 0

        // Old builds could save an unstarted break instead of the ready focus timer.
        if mode != .focus, !isRunning, !hasStarted {
            mode = .focus
            remaining = mode.duration(using: settings)
            shouldSaveHistory = true
            return
        }

        if mode == .focus, isRunning, let start = snapshot.countUpStart {
            countUpStart = start
            remaining = 0
            return
        }

        if snapshot.isRunning, let snapshotEndDate = snapshot.endDate {
            endDate = snapshotEndDate
            let timeLeft = snapshotEndDate.timeIntervalSinceNow
            if timeLeft > 0 {
                remaining = timeLeft
            } else {
                shouldSaveHistory = false
                completeSession(.expiredWhileClosed)
                return
            }
        } else {
            endDate = nil
            remaining = max(snapshot.remaining, 0)
        }

        if remaining == 0 {
            remaining = mode.duration(using: settings)
            hasStarted = false
        }
    }

    private static func loadSettings(key: String) -> PomodoroSettings? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(PomodoroSettings.self, from: data)
    }
}
