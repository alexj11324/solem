import Combine
import Foundation

/// Coordinates Apple-compliant in-app App Store review prompts (`requestReview`).
/// Never gates reviews behind a custom pre-prompt and enforces version/cooldown throttling.
@MainActor
final class ReviewPromptManager: ObservableObject {
    nonisolated static let appStoreReviewURL = URL(string: "https://apps.apple.com/app/id6846309214?action=write-review")!

    private enum Keys {
        static let firstLaunchAt = "solem.engagement.firstLaunchAt.v1"
        static let lastPromptedAt = "solem.review.lastPromptedAt.v1"
        static let lastPromptedVersion = "solem.review.lastPromptedVersion.v1"
    }

    private let defaults: UserDefaults
    private var hasPromptedThisLaunch = false

    init(defaults: UserDefaults = .standard, now: Date = .now) {
        self.defaults = defaults
        if defaults.object(forKey: Keys.firstLaunchAt) == nil {
            defaults.set(now, forKey: Keys.firstLaunchAt)
        }
    }

    nonisolated static var currentAppVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    }

    var firstLaunchAt: Date {
        defaults.object(forKey: Keys.firstLaunchAt) as? Date ?? .distantPast
    }

    var lastPromptedAt: Date? {
        defaults.object(forKey: Keys.lastPromptedAt) as? Date
    }

    var lastPromptedVersion: String? {
        defaults.string(forKey: Keys.lastPromptedVersion)
    }

    func shouldPrompt(
        completedSessions: Int,
        config: CatalogReviewPrompt,
        appVersion: String = ReviewPromptManager.currentAppVersion,
        now: Date = .now
    ) -> Bool {
        guard config.enabled, !hasPromptedThisLaunch else { return false }
        guard completedSessions >= config.minCompletedSessions else { return false }
        if config.minDaysSinceInstall > 0 {
            let elapsed = now.timeIntervalSince(firstLaunchAt)
            guard elapsed >= Double(config.minDaysSinceInstall) * 86_400 else { return false }
        }
        if config.oncePerAppVersion, lastPromptedVersion == appVersion {
            return false
        }
        if let lastPromptedAt {
            let cooldown = Double(config.cooldownDays) * 86_400
            guard now.timeIntervalSince(lastPromptedAt) >= cooldown else { return false }
        }
        return true
    }

    func recordPrompt(
        appVersion: String = ReviewPromptManager.currentAppVersion,
        now: Date = .now
    ) {
        hasPromptedThisLaunch = true
        defaults.set(now, forKey: Keys.lastPromptedAt)
        defaults.set(appVersion, forKey: Keys.lastPromptedVersion)
    }
}
