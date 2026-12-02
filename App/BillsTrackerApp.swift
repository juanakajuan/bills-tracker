import SwiftUI
import SwiftData

@main
struct BillsTrackerApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup {
            HomeView()
                .preferredColorScheme(.dark)
                .tint(.mint)
        }
        .modelContainer(Store.shared)
    }
}
