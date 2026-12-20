import SwiftUI

@main
struct OpenRouterCreditsApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    init() {
        _ = AppEnvironment.shared
    }

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}
