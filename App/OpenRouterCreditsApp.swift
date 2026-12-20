import SwiftUI

@main
struct OpenRouterCreditsApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var model: CreditsViewModel
    @StateObject private var settings: AppSettings
    @StateObject private var menuBar: MenuBarController

    init() {
        let settings = AppSettings()
        let model = CreditsViewModel(settings: settings)
        _model = StateObject(wrappedValue: model)
        _settings = StateObject(wrappedValue: settings)
        _menuBar = StateObject(wrappedValue: MenuBarController(model: model, settings: settings))
    }

    var body: some Scene {
        WindowGroup(id: AppConfig.mainWindowID) {
            ContentView(model: model, settings: settings)
        }
        #if os(macOS)
        .defaultSize(width: 460, height: 680)
        #endif
    }
}
