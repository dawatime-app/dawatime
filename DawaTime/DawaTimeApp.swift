import SwiftUI

@main
struct DawaTimeApp: App {
    @StateObject private var store = Store()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .tint(Theme.teal)
                .onAppear {
                    Notifications.shared.configure(store: store)
                    Notifications.shared.requestAuthorization()
                    Notifications.shared.rescheduleAll(store: store)
                }
                .onChange(of: scenePhase) { phase in
                    if phase == .active {
                        store.load()
                        Notifications.shared.rescheduleAll(store: store)
                    }
                }
        }
    }
}
