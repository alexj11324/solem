import Combine
import Foundation

/// Coordinates remotely configured, probabilistic promotional offer popups for non-Pro users.
/// Strictly fail-closed: disabled or missing remote configs never present anything.
@MainActor
final class PromoOfferManager: ObservableObject {
    @Published private(set) var foregroundEvaluationToken = 0
    struct CampaignState: Codable, Equatable {
        var displayCount: Int
        var lastDisplayedAt: Date?
    }

    private enum Keys {
        static let appOpenCount = "solem.engagement.appOpenCount.v1"
        static let campaigns = "solem.promo.campaigns.v1"
    }

    private let defaults: UserDefaults
    private var campaigns: [String: CampaignState]
    private var hasRecordedInitialOpen = false
    private var hasReturnedFromBackground = false
    private var hasPresentedThisCycle = false
    private var hasEvaluatedForegroundThisCycle = false

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Keys.campaigns),
           let decoded = try? JSONDecoder().decode([String: CampaignState].self, from: data) {
            campaigns = decoded
        } else {
            campaigns = [:]
        }
    }

    var appOpenCount: Int {
        defaults.integer(forKey: Keys.appOpenCount)
    }

    func state(for campaignID: String) -> CampaignState {
        campaigns[campaignID] ?? CampaignState(displayCount: 0, lastDisplayedAt: nil)
    }

    /// Marks the end of onboarding so we never interrupt a brand-new user with a promo popup immediately.
    func markOnboardingCompleted() {
        if appOpenCount == 0 {
            defaults.set(1, forKey: Keys.appOpenCount)
        }
        hasRecordedInitialOpen = true
        hasReturnedFromBackground = false
        hasEvaluatedForegroundThisCycle = true
    }

    /// Call when the app enters `.background` so the next foreground activation starts a fresh cycle.
    func recordSceneDidEnterBackground() {
        hasReturnedFromBackground = true
        hasPresentedThisCycle = false
        hasEvaluatedForegroundThisCycle = false
    }

    /// Tracks genuine app opens (cold launches after onboarding, or returns from `.background`).
    /// System sheets / Control Center (`.inactive` -> `.active`) do not increment opens or re-trigger offers.
    /// Returns `true` when this activation is eligible to evaluate `.onForeground` promo triggers.
    @discardableResult
    func recordForegroundActivation(hasCompletedOnboarding: Bool) -> Bool {
        guard hasCompletedOnboarding else { return false }
        if !hasRecordedInitialOpen {
            let nextCount = appOpenCount + 1
            defaults.set(nextCount, forKey: Keys.appOpenCount)
            hasRecordedInitialOpen = true
            hasReturnedFromBackground = false
            // Never trigger on the very first launch; eligible starting from the 2nd launch onward.
            return nextCount >= 2
        }
        guard hasReturnedFromBackground else { return false }
        hasReturnedFromBackground = false
        defaults.set(appOpenCount + 1, forKey: Keys.appOpenCount)
        return true
    }

    /// Signals observers after foreground catalog refresh so `.onForeground` triggers can evaluate.
    func signalForegroundEvaluation() {
        foregroundEvaluationToken &+= 1
    }

    /// Prevents stacking a promo offer in the same foreground cycle where another prompt (e.g. review) ran.
    func markEngagementShownThisCycle() {
        hasPresentedThisCycle = true
    }

    func usageCount(for metric: CatalogPromoOffer.UseMetric, completedSessions: Int) -> Int {
        switch metric {
        case .completedSessions:
            completedSessions
        case .appOpens:
            appOpenCount
        case .either:
            max(completedSessions, appOpenCount)
        }
    }

    func shouldAttempt(
        config: CatalogPromoOffer?,
        moment: CatalogPromoOffer.TriggerMoment,
        completedSessions: Int,
        isPro: Bool,
        isPurchasesConfigured: Bool,
        hasProContent: Bool,
        now: Date = .now,
        randomRoll: () -> Double = { Double.random(in: 0..<1) }
    ) -> Bool {
        guard let config, config.enabled, config.probability > 0 else { return false }
        guard isPurchasesConfigured, hasProContent, !isPro else { return false }
        guard !hasPresentedThisCycle else { return false }
        guard config.triggerMoments.contains(moment) else { return false }

        if moment == .onForeground {
            guard !hasEvaluatedForegroundThisCycle else { return false }
            hasEvaluatedForegroundThisCycle = true
        }

        let uses = usageCount(for: config.useMetric, completedSessions: completedSessions)
        guard uses >= config.minUses else { return false }
        if let maxUses = config.maxUses, uses > maxUses {
            return false
        }

        let campaign = state(for: config.campaignID)
        guard campaign.displayCount < config.maxDisplays else { return false }
        if let lastDisplayedAt = campaign.lastDisplayedAt {
            let cooldownSeconds = Double(config.cooldownHours) * 3600
            guard now.timeIntervalSince(lastDisplayedAt) >= cooldownSeconds else { return false }
        }

        return randomRoll() < config.probability
    }

    func recordDisplay(campaignID: String, now: Date = .now) {
        hasPresentedThisCycle = true
        var entry = state(for: campaignID)
        entry.displayCount += 1
        entry.lastDisplayedAt = now
        campaigns[campaignID] = entry

        if campaigns.count > 20 {
            let retainedKeys = campaigns
                .sorted { ($0.value.lastDisplayedAt ?? .distantPast) > ($1.value.lastDisplayedAt ?? .distantPast) }
                .prefix(20)
                .map(\.key)
            let retainedSet = Set(retainedKeys)
            campaigns = campaigns.filter { retainedSet.contains($0.key) }
        }

        if let data = try? JSONEncoder().encode(campaigns) {
            defaults.set(data, forKey: Keys.campaigns)
        }
    }
}
