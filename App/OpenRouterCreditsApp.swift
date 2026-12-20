import SwiftUI

@main
struct OpenRouterCreditsApp: App {
    @StateObject private var model = CreditsViewModel()

    var body: some Scene {
        WindowGroup(id: AppConfig.mainWindowID) {
            ContentView(model: model)
        }
        #if os(macOS)
        .defaultSize(width: 460, height: 640)
        #endif

        MenuBarExtra {
            MenuBarView(model: model)
        } label: {
            Text(model.menuBarText)
        }
        .menuBarExtraStyle(.window)
    }
}
