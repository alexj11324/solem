import SwiftUI

@main
struct SolemApp: App {
    @StateObject private var store: TimerStore
    @StateObject private var pro: ProStore
    @StateObject private var sync: FocusSync
    @StateObject private var health: FocusHealth
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("solem.onboarding.completed.v10") private var hasCompletedOnboarding = false

    init() {
        let pro = ProStore()
        _pro = StateObject(wrappedValue: pro)
        let health = FocusHealth()
        let store = TimerStore(hasProAccess: pro.isPro) { [weak health] in health?.record($0) }
        _health = StateObject(wrappedValue: health)
        _store = StateObject(wrappedValue: store)
        _sync = StateObject(wrappedValue: FocusSync(store: store))
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                if hasCompletedOnboarding {
                    TimerHomeView()
                        .transition(.opacity)
                } else {
                    OnboardingView {
                        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.85)) {
                            hasCompletedOnboarding = true
                        }
                    }
                    .transition(.opacity)
                }
            }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.85), value: hasCompletedOnboarding)
            .environmentObject(store)
                .environmentObject(pro)
                .environmentObject(sync)
                .environmentObject(health)
                .task { await pro.observeCustomerInfo() }
                .onChange(of: pro.isPro, initial: true) {
                    store.updateProAccess(pro.isPro)
                }
                .onChange(of: scenePhase, initial: true) {
                    guard scenePhase == .active else { return }
                    sync.activate()
                    health.activate()
                    // A short interruption must not cancel an in-flight catalog update.
                    Task {
                        if let catalog = await CatalogSync.shared.refresh() {
                            store.useCatalog(catalog)
                        }
                    }
                }
                .task(id: scenePhase) {
                    if scenePhase == .active { await pro.refresh() }
                }
        }
    }
}
