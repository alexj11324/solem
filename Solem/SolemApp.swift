import SwiftUI

@main
struct SolemApp: App {
    @StateObject private var store = TimerStore()
    @StateObject private var pro = ProStore()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            TimerHomeView()
                .environmentObject(store)
                .environmentObject(pro)
                .task { await pro.observeCustomerInfo() }
                .task(id: scenePhase) {
                    if scenePhase == .active { await pro.refresh() }
                }
        }
    }
}
