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
    @Published private(set) var completionNotice: String?

    @Published var settings: PomodoroSettings {
        didSet {
            saveSettings()
            if !hasStarted && !isRunning {
                remaining = mode.duration(using: settings)
            }
            persistNow()
        }
    }

    @Published private(set) var countUpStart: Date?
    private var endDate: Date?
    private var completionNoticeToken = UUID()
    private var ticker: Timer?
    private let settingsKey = "solem.settings.v1"
    private let snapshotKey = "solem.timerSnapshot.v1"
    private let completionNotificationID = "solem.sessionCompletion"

    init() {
        settings = Self.loadSettings(key: settingsKey) ?? .defaults
        remaining = mode.duration(using: settings)
        restoreSnapshot()
        if isRunning && countUpStart == nil {
            startTicker()
            tick()
        }
        updateIdleTimer()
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

    private func start() {
        if mode == .focus && !hasStarted && settings.focusMinutes == PomodoroSettings.unlimited {
            countUpStart = Date()
            isRunning = true
            hasStarted = true
            updateIdleTimer()
            persistNow()
            return
        }
        if remaining <= 0 {
            remaining = mode.duration(using: settings)
        }
        endDate = Date().addingTimeInterval(remaining)
        isRunning = true
        hasStarted = true
        startTicker()
        updateIdleTimer()
        scheduleCompletionNotification()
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

    func finishCountUp() {
        guard countUpStart != nil else { return }
        transitionToNextSession(notify: true)
    }

    func finishBreak() {
        guard mode != .focus, hasStarted else { return }
        transitionToNextSession(notify: true)
    }

    func refreshFromClock() {
        guard isRunning else { return }
        tick()
    }

    func persistNow() {
        let snapshot = TimerSnapshot(
            mode: mode,
            remaining: remaining,
            endDate: endDate,
            countUpStart: countUpStart,
            isRunning: isRunning,
            hasStarted: hasStarted,
            completedFocusSessions: completedFocusSessions
        )
        if let data = try? JSONEncoder().encode(snapshot) {
            UserDefaults.standard.set(data, forKey: snapshotKey)
        }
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
                content.body = self.mode == .focus ? "Time for a break." : "Time to focus again."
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
        UIApplication.shared.isIdleTimerDisabled = isRunning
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
            transitionToNextSession(notify: true)
        } else {
            remaining = newRemaining
        }
    }

    private func transitionToNextSession(notify: Bool) {
        let completedMode = mode
        countUpStart = nil
        ticker?.invalidate()
        ticker = nil
        endDate = nil
        isRunning = false
        hasStarted = false
        cancelCompletionNotification()

        if notify {
            completionFeedback()
            presentCompletionNotice(for: completedMode)
        }

        let shouldAutoStart: Bool
        if mode == .focus {
            completedFocusSessions += 1
            let total = max(settings.sessionsBeforeLongBreak, 1)
            mode = completedFocusSessions % total == 0 ? .longBreak : .shortBreak
            shouldAutoStart = settings.autoStartBreaks
        } else {
            mode = .focus
            shouldAutoStart = settings.autoStartFocus
        }

        remaining = mode.duration(using: settings)
        updateIdleTimer()
        persistNow()

        if shouldAutoStart {
            start()
        }
    }

    private func presentCompletionNotice(for completedMode: TimerMode) {
        let token = UUID()
        completionNoticeToken = token
        if completedMode == .focus {
            completionNotice = settings.autoStartBreaks ? "Focus complete · Break started" : "Focus complete · Start your break"
        } else {
            completionNotice = settings.autoStartFocus ? "Break complete · Focus started" : "Break complete · Ready to focus?"
        }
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
        guard let data = UserDefaults.standard.data(forKey: snapshotKey),
              let snapshot = try? JSONDecoder().decode(TimerSnapshot.self, from: data) else {
            return
        }

        mode = snapshot.mode
        completedFocusSessions = max(snapshot.completedFocusSessions, 0)
        hasStarted = snapshot.hasStarted
        isRunning = snapshot.isRunning

        if mode == .focus, isRunning, let start = snapshot.countUpStart {
            countUpStart = start
            remaining = 0
            return
        }

        if snapshot.isRunning, let snapshotEndDate = snapshot.endDate {
            let timeLeft = snapshotEndDate.timeIntervalSinceNow
            if timeLeft > 0 {
                endDate = snapshotEndDate
                remaining = timeLeft
            } else {
                endDate = nil
                isRunning = false
                hasStarted = false
                transitionToNextSession(notify: false)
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
