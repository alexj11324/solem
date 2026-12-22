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
    @Published private(set) var repeats = false
    @Published private var hasProAccess: Bool
    @Published private(set) var catalogRevision: String? = ContentCatalog.current?.revision

    @Published var settings: FocusSettings {
        didSet {
            guard oldValue != settings else { return }
            // Imports install their field timestamps first. Only an edit on this
            // device should advance those timestamps and request an upload.
            let localEdit = preferences.value != settings
            if localEdit { preferences.update(settings) }
            saveSettings()
            if !hasStarted && !isRunning {
                remaining = mode.duration(using: settings)
            }
            if isRunning, (oldValue.soundAndHaptics != settings.soundAndHaptics ||
                oldValue.useSystemAlarm != settings.useSystemAlarm ||
                (isAutoRepeatActive && (oldValue.shortBreakMinutes != settings.shortBreakMinutes ||
                    oldValue.longBreakMinutes != settings.longBreakMinutes ||
                    oldValue.sessionsBeforeLongBreak != settings.sessionsBeforeLongBreak))) {
                updateNotifications()
            }
            updateIdleTimer()
            if localEdit { saveLibraryChange() }
        }
    }

    @Published private(set) var countUpStart: Date?
    private let surfaces = TimerSurfaces()
    private var sessionDuration: TimeInterval?
    private var focusStartedAt: Date?
    private var repeatFocusDuration: TimeInterval?
    private var breakSessionID: String?
    private let onFocusCompleted: ((FocusSession) -> Void)?
    private var pendingCompletions: [FocusSession] = []
    private var endDate: Date?
    private var focusIntervals: [DateInterval]?
    private var ticker: Timer?
    private var isSceneActive = false
    private let settingsKey = "solem.settings.v1"
    private var archiveLoaded = false
    private var preferences: FocusPreferences
    private(set) var cloudAccount: Data?
    var onLibraryChange: (() -> Void)?
    // Schedule upcoming changes while iOS suspends the app. Refill the queue on each transition.
    private static let notificationIDs = ["solem.sessionCompletion"] + (1..<32).map { "solem.sessionCompletion.\($0)" }

    init(hasProAccess: Bool = false, onFocusCompleted: ((FocusSession) -> Void)? = nil) {
        self.onFocusCompleted = onFocusCompleted
        self.hasProAccess = hasProAccess
        let saved = Self.loadSettings(key: settingsKey) ?? .defaults
        settings = saved
        preferences = FocusPreferences(saved)
        remaining = mode.duration(using: settings)
        restoreSnapshot()
        if isRunning && countUpStart == nil {
            if ticker == nil { startTicker() }
            tick()
        }
        updateIdleTimer()
        surfaces.publish(display)
    }

    deinit {
        ticker?.invalidate()
        UIApplication.shared.isIdleTimerDisabled = false
    }

    func tapFeedback(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        guard settings.soundAndHaptics else { return }
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }

    func selectionFeedback() {
        guard settings.soundAndHaptics else { return }
        UISelectionFeedbackGenerator().selectionChanged()
    }

    func toggleRunning() {
        guard countUpStart == nil else { return }
        tapFeedback(.medium)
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
            focusStartedAt = mode == .focus ? now : nil
            remaining = focusMinutes.map { TimeInterval($0 * 60) } ?? mode.duration(using: settings)
            sessionDuration = remaining
        }
        isRunning = true
        hasStarted = true
        if mode == .focus && remaining == 0 {
            countUpStart = now
        } else {
            endDate = now.addingTimeInterval(remaining)
            startTicker()
        }
        updateSchedule(at: now)
    }

    private func pause() {
        let now = Date()
        let originalDeadline = endDate
        tick(at: now)
        guard isRunning, endDate == originalDeadline else { return }
        if mode == .focus, let endDate {
            if let focusIntervals {
                // A legacy deadline can still contain future breaks. Resume only the work.
                remaining = focusIntervals.reduce(0) { $0 + max(0, $1.end.timeIntervalSince(max(now, $1.start))) }
            } else {
                focusIntervals = [DateInterval(start: endDate.addingTimeInterval(-countdownDuration), end: endDate)]
            }
        }
        isRunning = false
        endDate = nil
        ticker?.invalidate()
        ticker = nil
        updateSchedule(at: now)
    }

    var breakSession: FocusSession? {
        guard mode != .focus, let breakSessionID else { return nil }
        return history.sessions.first { $0.id == breakSessionID }
    }

    func setRepeating(_ enabled: Bool) {
        refreshFromClock()
        guard !enabled || canUse(.intervals) else { return }
        guard repeats != enabled else { return }
        if enabled && mode != .focus && repeatFocusDuration == nil {
            let duration = TimerMode.focus.duration(using: settings)
            if duration > 0 { repeatFocusDuration = duration }
        }
        repeats = enabled
        updateNotifications()
        persistNow()
    }

    private func updateSchedule(at now: Date) {
        // Keep elapsed work, then project just the new focus windows through the deadline.
        // This is saved with the timer so even a cold launch can finish without replaying ticks.
        if let intervals = focusIntervals {
            var work = intervals.compactMap { interval -> DateInterval? in
                guard interval.start < now else { return nil }
                return DateInterval(start: interval.start, end: min(now, interval.end))
            }
            if let endDate, now < endDate {
                work.append(DateInterval(start: now, end: endDate))
            }
            focusIntervals = work
        }
        updateNotifications()
        updateIdleTimer()
        persistNow()
    }

    func giveUp() {
        refreshFromClock()
        guard hasStarted else { return }
        resetFocus()
        updateSchedule(at: .now)
    }

    private func resetFocus() {
        focusStartedAt = nil
        repeatFocusDuration = nil
        breakSessionID = nil
        focusIntervals = nil
        selectedTagID = nil
        mode = .focus
        countUpStart = nil
        ticker?.invalidate()
        ticker = nil
        endDate = nil
        sessionDuration = nil
        isRunning = false
        hasStarted = false
        remaining = mode.duration(using: settings)
    }

    func finishCountUp(at date: Date = .now) -> Bool {
        guard countUpStart != nil else { return false }
        return completeSession(.finishedByUser, at: date)
    }

    func finishBreak() {
        let originalDeadline = endDate
        refreshFromClock()
        guard mode != .focus, hasStarted, endDate == originalDeadline else { return }
        completeSession(.finishedByUser)
    }

    func dismissCompletion() {
        completedSession = nil
    }

    var suggestedBreak: TimerMode {
        breakMode(after: completedFocusSessions)
    }

    private func breakMode(after count: Int) -> TimerMode {
        count.isMultiple(of: max(settings.sessionsBeforeLongBreak, 1)) ? .longBreak : .shortBreak
    }

    func startSuggestedBreak() {
        guard let completedSession, mode == .focus, !hasStarted else { return }
        breakSessionID = completedSession.id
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
        let wasRepeating = isAutoRepeatActive
        let wasUsingAlarm = isSystemAlarmActive
        ContentCatalog.activate(catalog)
        catalogRevision = catalog.revision
        if wasRepeating != isAutoRepeatActive || wasUsingAlarm != isSystemAlarmActive { updateNotifications() }
        awards = FocusAwards(history: history, total: completedFocusSessions)
        surfaces.publish(display)
    }

    func updateProAccess(_ hasProAccess: Bool) {
        guard self.hasProAccess != hasProAccess else { return }
        let wasRepeating = isAutoRepeatActive
        let wasUsingAlarm = isSystemAlarmActive
        self.hasProAccess = hasProAccess
        if wasRepeating != isAutoRepeatActive || wasUsingAlarm != isSystemAlarmActive { updateNotifications() }
        surfaces.publish(display)
    }

    var isSystemAlarmActive: Bool {
        settings.useSystemAlarm && canUse(.systemAlarm)
    }

    func canUse(_ feature: CatalogFeature) -> Bool {
        hasProAccess || !ContentCatalog.requiresPro(feature, in: ContentCatalog.current)
    }

    func canUse(_ theme: SolemTheme) -> Bool {
        hasProAccess || !CatalogTheme.defaultRequiresPro(theme.id)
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
    func assignTag(_ id: String?, to sessionID: String) -> Bool {
        guard archiveLoaded, canAssignTag(id),
              let index = history.sessions.firstIndex(where: { $0.id == sessionID }) else { return false }
        guard history.sessions[index].tagID != id else { return true }
        history.sessions[index].tagID = id
        history.sessions[index].tagChangedAt = .now
        if completedSession?.id == sessionID { completedSession = history.sessions[index] }
        awards = FocusAwards(history: history, total: completedFocusSessions)
        saveLibraryChange()
        return true
    }

    func projectName(_ input: String, excluding id: String? = nil) -> String? {
        let name = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard archiveLoaded, canUse(.projectInsights), (1...40).contains(name.count),
              name.rangeOfCharacter(from: .newlines) == nil,
              name.caseInsensitiveCompare("Untagged") != .orderedSame,
              name.localizedCaseInsensitiveCompare(String(localized: "Untagged")) != .orderedSame,
              !tags.contains(where: {
                  $0.id != id && ($0.name.caseInsensitiveCompare(name) == .orderedSame ||
                      $0.displayName.localizedCaseInsensitiveCompare(name) == .orderedSame)
              })
        else { return nil }
        return name
    }

    @discardableResult
    func createProject(named input: String) -> FocusTag? {
        guard let name = projectName(input) else { return nil }
        let project = FocusTag(id: UUID().uuidString, name: name, createdAt: .now)
        projects.append(project)
        saveLibraryChange()
        return project
    }

    @discardableResult
    func renameProject(_ id: String, to input: String) -> Bool {
        guard let name = projectName(input, excluding: id),
              let index = projects.firstIndex(where: { $0.id == id && !$0.isArchived }) else { return false }
        guard projects[index].name != name else { return true }
        projects[index].name = name
        projects[index].renamedAt = .now
        saveLibraryChange()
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
        projects[index].archiveChangedAt = .now
        if archived, !hasStarted, selectedTagID == id { selectedTagID = nil }
        saveLibraryChange()
        return true
    }

    var effectiveTheme: SolemTheme {
        // The catalog reserves the default theme as a free fallback, and retired themes fall back cleanly.
        (settings.theme.engine.isFocusCurated && canUse(settings.theme))
            ? settings.theme
            : FocusSettings.defaults.theme
    }

    var isAutoRepeatActive: Bool {
        AutoRepeatPolicy.isActive(
            preferred: repeats, allowed: canUse(.intervals), isFocus: mode == .focus,
            isOpenEnded: countUpStart != nil, countdown: countdownDuration, nextFocus: repeatFocusDuration
        )
    }

    private var countdownDuration: TimeInterval {
        sessionDuration ?? mode.duration(using: settings)
    }

    private var focusDuration: TimeInterval {
        focusIntervals?.reduce(0) { $0 + $1.duration } ?? countdownDuration
    }

    var remainingFraction: Double? {
        let duration = countdownDuration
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
            let seconds = max(0, Int(remaining.rounded(.up)))
            clock = hasStarted ? .paused(seconds: seconds) : .ready(seconds: seconds)
        }
        let activeSound: String? = (mode == .focus && isRunning)
            ? (settings.soundscape != .off
                ? settings.soundscape.displayName
                : UserDefaults.standard.string(forKey: "solem.appleMusic.playlistName"))
            : nil
        return TimerDisplay(mode: mode, clock: clock, theme: effectiveTheme,
                            catalogRevision: ContentCatalog.current?.revision,
                            soundName: activeSound)
    }

    func refreshLiveActivity() {
        surfaces.publish(display)
    }

    private var timerSnapshot: TimerSnapshot {
        TimerSnapshot(
            mode: mode,
            remaining: remaining,
            endDate: endDate,
            countUpStart: countUpStart,
            sessionDuration: hasStarted ? sessionDuration : nil,
            isRunning: isRunning,
            hasStarted: hasStarted,
            completedFocusSessions: completedFocusSessions,
            repeats: repeats,
            repeatFocusDuration: repeatFocusDuration,
            breakSessionID: breakSessionID,
            focusIntervals: focusIntervals,
            focusStartedAt: focusStartedAt
        )
    }

    private func saveArchive(_ archive: TimerArchive) {
        guard archiveLoaded else { return }
        do {
            try archive.save()
            historyError = nil
        } catch {
            historyError = String(localized: "Couldn’t save your timer and focus history. Check your device storage.")
        }
    }

    func persistNow() {
        saveArchive(TimerArchive(timer: timerSnapshot, history: history, projects: projects,
                                 selectedTagID: selectedTagID, preferences: preferences, cloudAccount: cloudAccount))
        surfaces.publish(display)
        guard archiveLoaded, historyError == nil, !pendingCompletions.isEmpty else { return }
        let saved = pendingCompletions
        pendingCompletions.removeAll()
        for session in saved { onFocusCompleted?(session) }
        onLibraryChange?()
    }

    private func saveLibraryChange() {
        persistNow()
        onLibraryChange?()
    }

    var focusLibrary: FocusLibrary? {
        guard archiveLoaded, historyError == nil else { return nil }
        return FocusLibrary(history: history, tags: projects, total: completedFocusSessions, preferences: preferences)
    }

    func bindCloudAccount(_ account: Data) -> Bool {
        guard archiveLoaded else { return false }
        if cloudAccount == nil || historyError != nil {
            if cloudAccount == nil { cloudAccount = account }
            persistNow()
        }
        return historyError == nil
    }

    // Merge against the latest local state. Commit the new history together with
    // the live timer before publishing it, so a failed save cannot replace either.
    func mergeLibrary(_ incoming: FocusLibrary) throws {
        guard let local = focusLibrary else { throw CocoaError(.fileWriteUnknown) }
        let merged = try local.merging(incoming)
        guard merged != local else { return }
        let updated = FocusHistory(sessions: merged.sessions)
        var timer = timerSnapshot
        timer.completedFocusSessions = merged.total
        var selection = selectedTagID
        if !hasStarted && !isRunning {
            timer.remaining = mode.duration(using: merged.preferences.value)
            if merged.tags.contains(where: { $0.id == selection && $0.isArchived }) { selection = nil }
        }
        saveArchive(TimerArchive(timer: timer, history: updated, projects: merged.tags,
                                 selectedTagID: selection, preferences: merged.preferences, cloudAccount: cloudAccount))
        guard historyError == nil else { throw CocoaError(.fileWriteUnknown) }

        let completedKey = completedSession?.id
        history = updated
        projects = merged.tags
        selectedTagID = selection
        let countChanged = completedFocusSessions != merged.total
        completedFocusSessions = merged.total
        if countChanged && isAutoRepeatActive && isRunning { updateNotifications() }
        if let completedKey { completedSession = updated.sessions.first { $0.id == completedKey } }
        preferences = merged.preferences
        if settings != preferences.value { settings = preferences.value }
        awards = FocusAwards(history: updated, total: merged.total)
        surfaces.publish(display)
    }

    private func updateNotifications() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: Self.notificationIDs)
        Task { @MainActor in
            FocusAlarmManager.shared.cancelActiveAlarm()
        }
        guard let endDate else { return }

        let targetEndDate = endDate
        let shouldUseAlarm = isSystemAlarmActive
        let currentMode = mode
        let accentColor = effectiveTheme.accent
        let playSound = settings.soundAndHaptics

        Task { @MainActor [weak self] in
            guard let self, self.endDate == targetEndDate else { return }
            var alarmScheduled = false
            if shouldUseAlarm {
                let delay = targetEndDate.timeIntervalSinceNow
                if delay > 1 {
                    alarmScheduled = await FocusAlarmManager.shared.scheduleCountdown(
                        duration: delay,
                        mode: currentMode,
                        tintColor: accentColor,
                        playSound: playSound
                    )
                }
            }
            guard self.endDate == targetEndDate else {
                if alarmScheduled { FocusAlarmManager.shared.cancelActiveAlarm() }
                return
            }

            center.requestAuthorization(options: [.alert, .sound]) { [weak self] granted, _ in
                DispatchQueue.main.async {
                    if granted {
                        Task { @MainActor in
                            await PushTokenManager.shared.registerIfAuthorized()
                        }
                    }
                    guard let self, granted, self.endDate == targetEndDate else { return }
                    var deadline = targetEndDate
                    var nextMode = self.mode
                    var count = self.completedFocusSessions
                    let focus = self.repeatFocusDuration ?? self.countdownDuration
                    for (index, id) in Self.notificationIDs.enumerated() {
                        let skipFirstForAlarm = alarmScheduled && index == 0
                        if !skipFirstForAlarm {
                            let content = UNMutableNotificationContent()
                            if nextMode == .focus {
                                content.title = String(localized: "Focus complete")
                                let minutes = Int(focus / 60)
                                content.body = String(localized: "You stayed focused for \(minutes) minutes. Nice work.")
                            } else {
                                content.title = self.isAutoRepeatActive ? String(localized: "Time to focus") : String(localized: "Ready to focus?")
                            }
                            if self.settings.soundAndHaptics {
                                let soundName = nextMode == .focus ? "chime-focus-end.caf" : "chime-break-end.caf"
                                content.sound = UNNotificationSound(named: UNNotificationSoundName(soundName))
                            }
                            let delay = deadline.timeIntervalSinceNow
                            if delay > 1 {
                                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false)
                                center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
                            }
                        }
                        if nextMode == .focus { count += 1 }
                        guard self.isAutoRepeatActive else { break }
                        nextMode = nextMode == .focus ? self.breakMode(after: count) : .focus
                        let duration = nextMode == .focus ? focus : nextMode.duration(using: self.settings)
                        deadline = deadline.addingTimeInterval(duration)
                    }
                }
            }
        }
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
        if now >= endDate {
            completeSession(.timerElapsed, at: now)
        } else {
            remaining = endDate.timeIntervalSince(now)
        }
    }

    private enum SessionEnd { case timerElapsed, finishedByUser, expiredWhileClosed }

    @discardableResult
    private func completeSession(_ reason: SessionEnd, at now: Date = .now) -> Bool {
        // Advance from each actual deadline. A single save commits every elapsed focus
        // together with the next deadline, including after suspension or a cold launch.
        var boundary = reason == .finishedByUser ? now : endDate ?? now
        let finishingFocus = mode == .focus
        let previousCount = completedFocusSessions
        repeat {
            let nextMode: TimerMode
            let duration: TimeInterval
            if mode == .focus {
                let focused = countUpStart.map { boundary.timeIntervalSince($0) } ?? focusDuration
                guard focused >= TimeInterval(FocusSettings.minimumFocusMinutes * 60) else {
                    if countUpStart == nil {
                        resetFocus()
                        updateSchedule(at: now)
                    }
                    return false
                }
                completedFocusSessions += 1
                let session = FocusSession(number: completedFocusSessions, end: boundary,
                                           duration: focused, theme: effectiveTheme,
                                           focusDay: FocusHistory.day(for: boundary), focusIntervals: focusIntervals,
                                           tagID: selectedTagID, syncID: UUID().uuidString, startedAt: focusStartedAt)
                let recorded = history.insert(session, total: completedFocusSessions)
                pendingCompletions.append(recorded)
                guard isAutoRepeatActive else {
                    completedSession = recorded
                    resetFocus()
                    break
                }
                repeatFocusDuration = countdownDuration
                breakSessionID = recorded.id
                nextMode = suggestedBreak
                duration = nextMode.duration(using: settings)
            } else {
                guard isAutoRepeatActive, let focus = repeatFocusDuration else {
                    resetFocus()
                    break
                }
                breakSessionID = nil
                if tag(for: selectedTagID)?.isArchived == true { selectedTagID = nil }
                nextMode = .focus
                duration = focus
            }
            mode = nextMode
            focusStartedAt = mode == .focus ? boundary : nil
            focusIntervals = nil
            sessionDuration = duration
            boundary = boundary.addingTimeInterval(duration)
            endDate = boundary
            remaining = max(0, boundary.timeIntervalSince(now))
            isRunning = true
            hasStarted = true
        } while boundary <= now

        if completedFocusSessions != previousCount {
            awards = FocusAwards(history: history, total: completedFocusSessions)
        }
        if isRunning && ticker == nil { startTicker() }
        updateSchedule(at: now)
        if reason == .timerElapsed || (finishingFocus && reason == .finishedByUser) {
            completionFeedback(for: finishingFocus ? .focus : .shortBreak)
        }
        return true
    }

    private func completionFeedback(for finishedMode: TimerMode) {
        guard settings.soundAndHaptics else { return }
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
        Task { @MainActor in
            FocusSoundPlayer.shared.playCompletionChime(for: finishedMode)
        }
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
            guard archive?.preferences?.isValid != false else { throw CocoaError(.fileReadCorruptFile) }
            archiveLoaded = true
        } catch {
            historyError = String(localized: "Couldn’t load your focus history. Reopen Solem before starting another session.")
            return
        }
        guard let archive else { return }
        cloudAccount = archive.cloudAccount
        if let saved = archive.preferences {
            preferences = saved
            settings = saved.value
        }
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
        focusStartedAt = snapshot.focusStartedAt
        sessionDuration = snapshot.sessionDuration ?? mode.duration(using: settings)
        completedFocusSessions = max(snapshot.completedFocusSessions, 0)
        awards = FocusAwards(history: history, total: completedFocusSessions)
        hasStarted = snapshot.hasStarted
        isRunning = snapshot.isRunning
        repeats = snapshot.repeats ?? false
        repeatFocusDuration = snapshot.repeatFocusDuration
        breakSessionID = snapshot.breakSessionID
        focusIntervals = snapshot.focusIntervals
        if !hasStarted, tag(for: selectedTagID)?.isArchived == true {
            selectedTagID = nil
            shouldSaveHistory = true
        }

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

    private static func loadSettings(key: String) -> FocusSettings? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(FocusSettings.self, from: data)
    }
}
