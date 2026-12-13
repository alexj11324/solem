import Combine
import UIKit
import UserNotifications

/// Only a confirmed, auto-renewing free trial supplies an end date.
/// iOS notification permission is the only user preference.
@MainActor
final class TrialReminder: NSObject, ObservableObject {
    nonisolated static let identifier = "solem.trialEnding"
    static let leadTime: TimeInterval = 48 * 60 * 60
    private let center = UNUserNotificationCenter.current()

    enum Issue { case permission, needsAuthorization, scheduling }
    @Published private(set) var issue: Issue?
    @Published private(set) var canNotify = false
    private var trialEnd: Date?
    private var shouldAsk = false
    private var isUpdating = false
    private var needsUpdate = false

    override init() {
        super.init()
        center.delegate = self
    }

    func update(trialEnd: Date?, requestPermission: Bool = false) async {
        if self.trialEnd != trialEnd { shouldAsk = false }
        self.trialEnd = trialEnd
        shouldAsk = shouldAsk || requestPermission
        // Stream updates, purchase results and foreground refreshes can arrive
        // during the system prompt. Finish one write, then apply the latest state.
        needsUpdate = true
        guard !isUpdating else { return }
        isUpdating = true
        defer { isUpdating = false }
        while needsUpdate {
            needsUpdate = false
            await reconcile()
        }
    }

    private func reconcile() async {
        var settings = await center.notificationSettings()
        guard !needsUpdate else { return }
        let ask = shouldAsk
        shouldAsk = false
        if let trialEnd, trialEnd.timeIntervalSinceNow > Self.leadTime,
           settings.authorizationStatus == .notDetermined && ask {
            do {
                _ = try await center.requestAuthorization(options: [.alert, .sound])
                settings = await center.notificationSettings()
            } catch {
                cancel(.scheduling)
                return
            }
        }
        guard !needsUpdate else { return }
        let canDisplay = settings.alertSetting == .enabled || settings.lockScreenSetting == .enabled
            || settings.notificationCenterSetting == .enabled
        canNotify = settings.authorizationStatus == .authorized && canDisplay
        guard let trialEnd, trialEnd.timeIntervalSinceNow > Self.leadTime else {
            cancel(canNotify || settings.authorizationStatus == .notDetermined ? nil : .permission)
            return
        }
        if settings.authorizationStatus == .notDetermined {
            cancel(.needsAuthorization)
            return
        }
        guard canNotify else {
            cancel(.permission)
            return
        }
        let content = UNMutableNotificationContent()
        content.title = String(localized: "Your trial ends in 2 days")
        content.body = String(localized: "Tap to review your subscription in the App Store.")
        content.sound = .default
        let interval = trialEnd.timeIntervalSinceNow - Self.leadTime
        guard interval >= 1 else {
            cancel(nil)
            return
        }
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        do {
            try await center.add(UNNotificationRequest(identifier: Self.identifier,
                                                       content: content, trigger: trigger))
            issue = nil
        } catch {
            cancel(.scheduling)
        }
    }

    private func cancel(_ issue: Issue?) {
        self.issue = issue
        center.removePendingNotificationRequests(withIdentifiers: [Self.identifier])
    }
}

extension TrialReminder: UNUserNotificationCenterDelegate {
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                             willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        notification.request.identifier == Self.identifier ? [.banner, .list] : []
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                             didReceive response: UNNotificationResponse) async {
        guard response.notification.request.identifier == Self.identifier,
              response.actionIdentifier == UNNotificationDefaultActionIdentifier,
              let url = URL(string: "https://apps.apple.com/account/subscriptions") else { return }
        await UIApplication.shared.open(url)
    }
}
