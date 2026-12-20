import Foundation

/// 앱 전역 객체(설정, 잔액 모델, 메인 윈도우, 메뉴 막대)를 앱 수명 동안 한 번만 생성해 유지한다.
@MainActor
final class AppEnvironment {
    static let shared = AppEnvironment()

    let settings: AppSettings
    let model: CreditsViewModel
    let mainWindow: MainWindowController
    let menuBar: MenuBarController

    private init() {
        let settings = AppSettings()
        let model = CreditsViewModel(settings: settings)
        let mainWindow = MainWindowController(model: model, settings: settings)
        let menuBar = MenuBarController(
            model: model,
            settings: settings,
            onOpenApp: { [weak mainWindow] in
                mainWindow?.showMainWindow()
            }
        )

        self.settings = settings
        self.model = model
        self.mainWindow = mainWindow
        self.menuBar = menuBar

        AppDelegate.onOpenMainWindow = { [weak mainWindow] in
            mainWindow?.showMainWindow()
        }
    }
}
