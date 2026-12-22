import Combine
import Foundation
import SwiftUI
#if canImport(AlarmKit)
import ActivityKit
import AlarmKit
#endif

#if canImport(AlarmKit)
@available(iOS 26.0, *)
struct SolemAlarmMetadata: AlarmMetadata {
    let modeRawValue: String
}
#endif

/// Schedules iOS 26+ AlarmKit system countdown alarms so focus/break completions can alert
/// reliably even when the device is muted or in Focus mode.
@MainActor
final class FocusAlarmManager: ObservableObject {
    static let shared = FocusAlarmManager()

    private static let activeAlarmIDKey = "solem.alarmkit.activeID.v1"

    @Published private(set) var authorizationDenied = false

    private var activeAlarmID: UUID? {
        get {
            UserDefaults.standard.string(forKey: Self.activeAlarmIDKey).flatMap(UUID.init(uuidString:))
        }
        set {
            if let newValue {
                UserDefaults.standard.set(newValue.uuidString, forKey: Self.activeAlarmIDKey)
            } else {
                UserDefaults.standard.removeObject(forKey: Self.activeAlarmIDKey)
            }
        }
    }

    var isSupported: Bool {
        #if canImport(AlarmKit)
        if #available(iOS 26.0, *) {
            return true
        }
        #endif
        return false
    }

    private init() {
        refreshAuthorizationState()
    }

    func refreshAuthorizationState() {
        #if canImport(AlarmKit)
        if #available(iOS 26.0, *) {
            authorizationDenied = AlarmManager.shared.authorizationState == .denied
        }
        #endif
    }

    func requestAuthorization() async -> Bool {
        #if canImport(AlarmKit)
        if #available(iOS 26.0, *) {
            let state = AlarmManager.shared.authorizationState
            switch state {
            case .authorized:
                authorizationDenied = false
                return true
            case .denied:
                authorizationDenied = true
                return false
            case .notDetermined:
                do {
                    let result = try await AlarmManager.shared.requestAuthorization()
                    let granted = result == .authorized
                    authorizationDenied = result == .denied
                    return granted
                } catch {
                    return false
                }
            @unknown default:
                return false
            }
        }
        #endif
        return false
    }

    /// Schedules a system-level AlarmKit countdown for the active focus or break phase.
    /// Returns `true` if AlarmKit accepted the schedule, or `false` to fall back to UserNotifications.
    @discardableResult
    func scheduleCountdown(
        duration: TimeInterval,
        mode: TimerMode,
        tintColor: Color,
        playSound: Bool
    ) async -> Bool {
        cancelActiveAlarm()
        guard duration > 1 else { return false }

        #if canImport(AlarmKit)
        if #available(iOS 26.0, *) {
            if AlarmManager.shared.authorizationState == .notDetermined {
                _ = await requestAuthorization()
            }
            guard AlarmManager.shared.authorizationState == .authorized else {
                refreshAuthorizationState()
                return false
            }

            let alertTitle: LocalizedStringResource = mode == .focus
                ? "Focus complete"
                : "Break complete"
            let countdownTitle: LocalizedStringResource = mode == .focus
                ? "Focus"
                : (mode == .shortBreak ? "Short Break" : "Long Break")

            let alert: AlarmPresentation.Alert
            if #available(iOS 26.1, *) {
                alert = AlarmPresentation.Alert(title: alertTitle)
            } else {
                alert = AlarmPresentation.Alert(
                    title: alertTitle,
                    stopButton: AlarmButton(text: "Done", textColor: .white, systemImageName: "checkmark")
                )
            }

            let presentation = AlarmPresentation(
                alert: alert,
                countdown: AlarmPresentation.Countdown(title: countdownTitle)
            )
            let attributes = AlarmAttributes(
                presentation: presentation,
                metadata: SolemAlarmMetadata(modeRawValue: mode.rawValue),
                tintColor: tintColor
            )
            let sound: AlertConfiguration.AlertSound = playSound
                ? .named(mode == .focus ? "chime-focus-end.caf" : "chime-break-end.caf")
                : .default

            let id = UUID()
            let configuration = AlarmManager.AlarmConfiguration.timer(
                duration: duration,
                attributes: attributes,
                sound: sound
            )

            do {
                _ = try await AlarmManager.shared.schedule(id: id, configuration: configuration)
                activeAlarmID = id
                return true
            } catch {
                return false
            }
        }
        #endif
        return false
    }

    func cancelActiveAlarm() {
        #if canImport(AlarmKit)
        if #available(iOS 26.0, *) {
            if let id = activeAlarmID {
                try? AlarmManager.shared.cancel(id: id)
                activeAlarmID = nil
            }
            if let existing = try? AlarmManager.shared.alarms {
                for alarm in existing {
                    try? AlarmManager.shared.cancel(id: alarm.id)
                }
            }
        }
        #endif
    }
}
