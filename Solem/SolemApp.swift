import SwiftUI

@main
struct SolemApp: App {
    @StateObject private var store: TimerStore
    @StateObject private var pro: ProStore
    @StateObject private var sync: FocusSync
    @StateObject private var health: FocusHealth
    @StateObject private var reviewPrompt = ReviewPromptManager()
    @StateObject private var promoOffer = PromoOfferManager()
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("solem.onboarding.completed.v10") private var hasCompletedOnboarding = false
    @AppStorage("solem.proWelcome.completed.v1") private var hasSeenProWelcome = false

    private var showsProWelcome: Bool {
        hasCompletedOnboarding && pro.isPro && !pro.isTransacting && !pro.isPricingVisible && !hasSeenProWelcome
    }

    init() {
        let pro = ProStore()
        _pro = StateObject(wrappedValue: pro)
        let health = FocusHealth()
        let store = TimerStore(hasProAccess: pro.isPro) { [weak health, weak pro] session in
            guard pro?.isPro == true || !ContentCatalog.requiresPro(.appleHealth, in: ContentCatalog.current) else { return }
            health?.record(session)
        }
        _health = StateObject(wrappedValue: health)
        _store = StateObject(wrappedValue: store)
        _sync = StateObject(wrappedValue: FocusSync(store: store))
    }

    private func applyEntitlementGates() {
        if store.canUse(.cloudSync) {
            sync.activate()
        } else {
            sync.deactivate()
        }
        if store.canUse(.appleHealth) {
            health.activate()
        }
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                if hasCompletedOnboarding {
                    TimerHomeView()
                        .allowsHitTesting(!showsProWelcome)
                        .accessibilityHidden(showsProWelcome)
                        .transition(.opacity)
                    if showsProWelcome {
                        ProWelcomeView {
                            hasSeenProWelcome = true
                        }
                        .transition(.opacity)
                    }
                } else {
                    OnboardingView {
                        promoOffer.markOnboardingCompleted()
                        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.85)) {
                            hasCompletedOnboarding = true
                        }
                    }
                    .transition(.opacity)
                }
            }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.85), value: hasCompletedOnboarding)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.35), value: showsProWelcome)
            .environmentObject(store)
                .environmentObject(pro)
                .environmentObject(sync)
                .environmentObject(health)
                .environmentObject(reviewPrompt)
                .environmentObject(promoOffer)
                .task { await pro.observeCustomerInfo() }
                .onChange(of: pro.isPro, initial: true) {
                    store.updateProAccess(pro.isPro)
                    applyEntitlementGates()
                }
                .onChange(of: scenePhase, initial: true) { _, newPhase in
                    if newPhase == .background {
                        promoOffer.recordSceneDidEnterBackground()
                        return
                    }
                    guard newPhase == .active else { return }
                    let shouldEvaluateForegroundPromo = promoOffer.recordForegroundActivation(
                        hasCompletedOnboarding: hasCompletedOnboarding
                    )
                    applyEntitlementGates()
                    // A short interruption must not cancel an in-flight catalog update.
                    Task {
                        if let catalog = await CatalogSync.shared.refresh() {
                            store.useCatalog(catalog)
                            applyEntitlementGates()
                        }
                        if shouldEvaluateForegroundPromo {
                            promoOffer.signalForegroundEvaluation()
                        }
                    }
                }
                .task(id: scenePhase) {
                    if scenePhase == .active { await pro.refresh() }
                }
        }
    }
}
