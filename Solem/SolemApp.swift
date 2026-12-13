import SwiftUI

@main
struct SolemApp: App {
    @StateObject private var store: TimerStore
    @StateObject private var pro: ProStore
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let pro = ProStore()
        _pro = StateObject(wrappedValue: pro)
        _store = StateObject(wrappedValue: TimerStore(hasProAccess: pro.isPro))
    }

    var body: some Scene {
        WindowGroup {
            TimerHomeView()
                .environmentObject(store)
                .environmentObject(pro)
                .task { await pro.observeCustomerInfo() }
                .onChange(of: pro.isPro, initial: true) {
                    store.updateProAccess(pro.isPro)
                }
                .onChange(of: scenePhase, initial: true) {
                    guard scenePhase == .active else { return }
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
