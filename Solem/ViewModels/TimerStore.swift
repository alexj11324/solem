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
    @Published private(set) var completionNotice: String?
    @Published private(set) var completedSession: FocusSession?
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
    private var endDate: Date?
    private var completionNoticeToken = UUID()
    private var ticker: Timer?
    private var isSceneActive = false
    private let settingsKey = "solem.settings.v1"
    private var archiveLoaded = false
    private let completionNotificationID = "solem.sessionCompletion"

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
        completionNotice = nil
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
            completionNotice = nil
            start(focusMinutes: minutes)
        default:
            return
        }
    }

    private func start(focusMinutes: Int? = nil) {
        if mode == .focus { dismissCompletion() }
        if !hasStarted {
            remaining = focusMinutes.map { TimeInterval($0 * 60) } ?? mode.duration(using: settings)
            sessionDuration = remaining
        }
        isRunning = true
        hasStarted = true
        if mode == .focus && remaining == 0 {
            countUpStart = Date()
        } else {
            endDate = Date().addingTimeInterval(remaining)
            startTicker()
            scheduleCompletionNotification()
        }
        updateIdleTimer()
        persistNow()
    }

    private func pause() {
        guard isRunning else { return }
        remaining = max(endDate?.timeIntervalSinceNow ?? remaining, 0)
        isRunning = false
        endDate = nil
        ticker?.invalidate()
        ticker = nil
        cancelCompletionNotification()
        updateIdleTimer()
        persistNow()
    }

    func giveUp() {
        refreshFromClock()
        guard mode == .focus, hasStarted else { return }
        resetFocus()
    }

    private func resetFocus() {
        completionNotice = nil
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
        hasProAccess || ContentCatalog.current?.requiresPro(feature) != true
    }

    func canUse(_ theme: SolemTheme) -> Bool {
        let requiresPro = theme.catalogEntry(in: ContentCatalog.current)?.isProOnly
            ?? CatalogTheme.defaultRequiresPro(theme.id)
        return hasProAccess || !requiresPro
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

    var remainingFraction: Double? {
        guard hasStarted, countUpStart == nil, countdownDuration > 0 else { return nil }
        return min(1, max(0, remaining / countdownDuration))
    }

    private var display: TimerDisplay {
        let clock: TimerDisplay.Clock
        if let countUpStart {
            clock = .elapsed(since: countUpStart)
        } else if let endDate {
            clock = .countdown(start: endDate.addingTimeInterval(-countdownDuration), end: endDate)
        } else {
            let seconds = max(0, Int(remaining.rounded(.up)))
            clock = hasStarted ? .paused(seconds: seconds) : .ready(seconds: seconds)
        }
        return TimerDisplay(mode: mode, clock: clock, theme: effectiveTheme,
                            catalogRevision: ContentCatalog.current?.revision)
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
            completedFocusSessions: completedFocusSessions
        )
        if archiveLoaded {
            do {
                try TimerArchive(timer: snapshot, history: history).save()
                historyError = nil
            } catch {
                historyError = "Couldn’t save your timer and focus history. Check your device storage."
            }
        }
        surfaces.publish(display)
    }

    private func scheduleCompletionNotification() {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { [weak self] granted, _ in
            DispatchQueue.main.async {
                guard let self, granted, self.isRunning, let endDate = self.endDate else { return }
                let interval = endDate.timeIntervalSinceNow
                guard interval > 1 else { return }

                let content = UNMutableNotificationContent()
                content.title = self.mode == .focus ? "Focus complete" : "Break complete"
                if self.mode == .focus {
                    let minutes = Int(self.countdownDuration / 60)
                    content.body = "You stayed focused for \(minutes) minutes. Nice work."
                } else {
                    content.body = "Ready to focus again?"
                }
                if self.settings.soundAndHaptics {
                    content.sound = .default
                }

                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
                let request = UNNotificationRequest(
                    identifier: self.completionNotificationID,
                    content: content,
                    trigger: trigger
                )
                center.add(request)
            }
        }
    }

    private func cancelCompletionNotification() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [completionNotificationID])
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

    private func tick() {
        guard isRunning, let endDate else { return }
        let newRemaining = endDate.timeIntervalSinceNow
        if newRemaining <= 0 {
            completeSession(.timerElapsed)
        } else {
            remaining = newRemaining
        }
    }

    private enum SessionEnd { case timerElapsed, finishedByUser, expiredWhileClosed }

    @discardableResult
    private func completeSession(_ reason: SessionEnd, at date: Date = .now) -> Bool {
        let completedMode = mode
        if completedMode == .focus {
            let end = endDate ?? date
            let duration = countUpStart.map { end.timeIntervalSince($0) } ?? countdownDuration
            guard duration >= TimeInterval(PomodoroSettings.minimumFocusMinutes * 60) else {
                // An early count-up can continue. An expired, shorter legacy countdown cannot.
                if countUpStart == nil { resetFocus() }
                return false
            }
            completedFocusSessions += 1
            let session = FocusSession(id: completedFocusSessions, end: end,
                                       duration: duration, theme: effectiveTheme,
                                       focusDay: FocusHistory.day(for: end))
            history.sessions.append(session)
            awards = FocusAwards(history: history, total: completedFocusSessions)
            completedSession = session
        }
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
        if reason != .expiredWhileClosed {
            completionFeedback()
            if completedMode != .focus { presentBreakNotice(startingFocus: shouldAutoStart) }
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

    private func presentBreakNotice(startingFocus: Bool) {
        let token = UUID()
        completionNoticeToken = token
        completionNotice = startingFocus ? "Break complete · Focus started" : "Break complete"
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) { [weak self] in
            guard self?.completionNoticeToken == token else { return }
            self?.completionNotice = nil
        }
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
