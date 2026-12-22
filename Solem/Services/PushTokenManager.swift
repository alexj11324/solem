import Combine
import Foundation
import UIKit
import UserNotifications

/// Registers for APNs remote notifications when notification permission is granted and uploads
/// the anonymous device token (with locale, timezone, Pro status, completed sessions, and
/// explicit marketing opt-in) to Solem's push worker.
@MainActor
final class PushTokenManager: ObservableObject {
    static let shared = PushTokenManager()

    private static let endpoint = URL(string: "https://solem-push.orvilo-preview.workers.dev/v1/devices")!
    private static let lastSignatureKey = "solem.push.lastSignature.v3"
    private static let lastUploadDateKey = "solem.push.lastUploadDate.v3"
    private static let lastTokenHexKey = "solem.push.lastTokenHex.v1"
    private static let marketingOptInKey = "solem.push.marketingOptIn.v1"
    private static let reuploadInterval: TimeInterval = 24 * 60 * 60

    @Published private(set) var marketingOptIn: Bool

    private var currentTokenHex: String?
    private var isPro = false
    private var completedSessions = 0

    private init() {
        marketingOptIn = UserDefaults.standard.bool(forKey: Self.marketingOptInKey)
        currentTokenHex = UserDefaults.standard.string(forKey: Self.lastTokenHexKey)
    }

    func setMarketingOptIn(_ enabled: Bool) async {
        if enabled {
            let center = UNUserNotificationCenter.current()
            let settings = await center.notificationSettings()
            if settings.authorizationStatus == .notDetermined {
                _ = try? await center.requestAuthorization(options: [.alert, .sound])
            }
            let refreshed = await center.notificationSettings()
            guard refreshed.authorizationStatus == .authorized
                || refreshed.authorizationStatus == .provisional
                || refreshed.authorizationStatus == .ephemeral else {
                marketingOptIn = false
                UserDefaults.standard.set(false, forKey: Self.marketingOptInKey)
                return
            }
            UIApplication.shared.registerForRemoteNotifications()
        }

        marketingOptIn = enabled
        UserDefaults.standard.set(enabled, forKey: Self.marketingOptInKey)
        if let token = currentTokenHex {
            upload(hexToken: token)
        }
    }

    func updateContext(isPro: Bool, completedSessions: Int) {
        let changed = self.isPro != isPro || self.completedSessions != completedSessions
        self.isPro = isPro
        self.completedSessions = max(0, completedSessions)
        if changed, let token = currentTokenHex {
            upload(hexToken: token)
        }
    }

    func registerIfAuthorized() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            UIApplication.shared.registerForRemoteNotifications()
        case .notDetermined, .denied:
            break
        @unknown default:
            break
        }
    }

    func handleDeviceToken(_ deviceToken: Data) {
        let hexToken = deviceToken.map { String(format: "%02x", $0) }.joined()
        guard hexToken.count >= 64 else { return }
        currentTokenHex = hexToken
        UserDefaults.standard.set(hexToken, forKey: Self.lastTokenHexKey)
        upload(hexToken: hexToken)
    }

    private func upload(hexToken: String) {
        #if DEBUG
        let environment = "sandbox"
        #else
        let environment = "production"
        #endif

        let locale = Locale.preferredLanguages.first ?? Locale.current.identifier
        let timezone = TimeZone.current.identifier
        let appVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.2"
        let osVersion = UIDevice.current.systemVersion

        let signature = "\(hexToken)|\(environment)|\(locale)|\(timezone)|\(appVersion)|\(osVersion)|\(isPro)|\(completedSessions)|\(marketingOptIn)"
        let defaults = UserDefaults.standard
        let lastSignature = defaults.string(forKey: Self.lastSignatureKey)
        let lastDate = defaults.object(forKey: Self.lastUploadDateKey) as? Date ?? .distantPast

        if lastSignature == signature, Date().timeIntervalSince(lastDate) < Self.reuploadInterval {
            return
        }

        let body: [String: Any] = [
            "token": hexToken,
            "environment": environment,
            "locale": locale,
            "timezone": timezone,
            "appVersion": appVersion,
            "osVersion": osVersion,
            "isPro": isPro,
            "completedSessions": completedSessions,
            "marketingOptIn": marketingOptIn,
        ]

        Task {
            guard let jsonData = try? JSONSerialization.data(withJSONObject: body) else { return }
            var request = URLRequest(url: Self.endpoint)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.timeoutInterval = 15
            request.httpBody = jsonData

            do {
                let (_, response) = try await URLSession.shared.data(for: request)
                if let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) {
                    defaults.set(signature, forKey: Self.lastSignatureKey)
                    defaults.set(Date(), forKey: Self.lastUploadDateKey)
                }
            } catch {
                // Fail silently; will retry automatically on next foreground launch.
            }
        }
    }
}
