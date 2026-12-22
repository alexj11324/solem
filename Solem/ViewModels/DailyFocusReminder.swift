import Combine
import Foundation
import UserNotifications

/// Manages an optional daily local notification that gently reminds the user to start a focus session.
@MainActor
final class DailyFocusReminder: ObservableObject {
    nonisolated static let identifier = "solem.dailyFocusReminder"

    private static let enabledKey = "solem.dailyReminder.enabled.v1"
    private static let hourKey = "solem.dailyReminder.hour.v1"
    private static let minuteKey = "solem.dailyReminder.minute.v1"

    @Published private(set) var isEnabled: Bool
    @Published private(set) var hour: Int
    @Published private(set) var minute: Int
    @Published private(set) var permissionDenied = false

    private let center = UNUserNotificationCenter.current()
    private let defaults = UserDefaults.standard

    init() {
        if defaults.object(forKey: Self.enabledKey) != nil {
            isEnabled = defaults.bool(forKey: Self.enabledKey)
        } else {
            isEnabled = true
        }
        if defaults.object(forKey: Self.hourKey) != nil {
            hour = max(0, min(23, defaults.integer(forKey: Self.hourKey)))
        } else {
            hour = 9
        }
        if defaults.object(forKey: Self.minuteKey) != nil {
            minute = max(0, min(59, defaults.integer(forKey: Self.minuteKey)))
        } else {
            minute = 30
        }
    }

    var reminderTime: Date {
        var components = DateComponents()
        components.hour = hour
        components.minute = minute
        return Calendar.current.date(from: components) ?? Date()
    }

    func setEnabled(_ enabled: Bool) async {
        if !enabled {
            isEnabled = false
            permissionDenied = false
            defaults.set(false, forKey: Self.enabledKey)
            center.removePendingNotificationRequests(withIdentifiers: [Self.identifier])
            return
        }

        let granted = await requestAuthorizationIfNeeded()
        guard granted else {
            isEnabled = false
            permissionDenied = true
            defaults.set(false, forKey: Self.enabledKey)
            center.removePendingNotificationRequests(withIdentifiers: [Self.identifier])
            return
        }

        permissionDenied = false
        isEnabled = true
        defaults.set(true, forKey: Self.enabledKey)
        await scheduleNotification()
        await PushTokenManager.shared.registerIfAuthorized()
    }

    func setTime(_ date: Date) async {
        let components = Calendar.current.dateComponents([.hour, .minute], from: date)
        hour = max(0, min(23, components.hour ?? 9))
        minute = max(0, min(59, components.minute ?? 30))
        defaults.set(hour, forKey: Self.hourKey)
        defaults.set(minute, forKey: Self.minuteKey)
        if isEnabled {
            await scheduleNotification()
        }
    }

    func refreshAuthorizationStatus() async {
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .denied:
            permissionDenied = isEnabled
            if isEnabled {
                isEnabled = false
                defaults.set(false, forKey: Self.enabledKey)
                center.removePendingNotificationRequests(withIdentifiers: [Self.identifier])
            }
        case .authorized, .provisional, .ephemeral:
            permissionDenied = false
            if isEnabled {
                await scheduleNotification()
            }
        case .notDetermined:
            permissionDenied = false
        @unknown default:
            break
        }
    }

    private func requestAuthorizationIfNeeded() async -> Bool {
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        case .denied:
            return false
        case .notDetermined:
            do {
                return try await center.requestAuthorization(options: [.alert, .sound])
            } catch {
                return false
            }
        @unknown default:
            return false
        }
    }

    private func scheduleNotification() async {
        center.removePendingNotificationRequests(withIdentifiers: [Self.identifier])

        let content = UNMutableNotificationContent()
        content.title = String(localized: "Time for a quiet session")
        content.body = String(localized: "Set your timer and ease into deep focus.")
        content.sound = UNNotificationSound(named: UNNotificationSoundName("chime-break-end.caf"))

        var dateComponents = DateComponents()
        dateComponents.hour = hour
        dateComponents.minute = minute
        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(identifier: Self.identifier, content: content, trigger: trigger)

        try? await center.add(request)
    }
}
