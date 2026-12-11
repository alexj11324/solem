import SwiftUI

@main
struct SolemApp: App {
    @StateObject private var store = TimerStore()

    var body: some Scene {
        WindowGroup {
            TimerHomeView()
                .environmentObject(store)
                .preferredColorScheme(.light)
        }
    }
}
