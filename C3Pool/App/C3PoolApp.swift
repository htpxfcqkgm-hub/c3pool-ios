import SwiftUI

@main
struct C3PoolApp: App {
    @StateObject private var settings = AppSettings()

    init() {
        CrashLogger.install()
        CrashLogger.markLaunch()
        WatchSync.shared.activate()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(settings)
                .tint(Theme.accent)
        }
    }
}
