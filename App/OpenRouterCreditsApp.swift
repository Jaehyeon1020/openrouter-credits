import SwiftUI

@main
struct OpenRouterCreditsApp: App {
    @StateObject private var model: CreditsViewModel
    @StateObject private var menuBar: MenuBarController

    init() {
        let model = CreditsViewModel()
        _model = StateObject(wrappedValue: model)
        _menuBar = StateObject(wrappedValue: MenuBarController(model: model))
    }

    var body: some Scene {
        WindowGroup(id: AppConfig.mainWindowID) {
            ContentView(model: model)
        }
        #if os(macOS)
        .defaultSize(width: 460, height: 640)
        #endif
    }
}
