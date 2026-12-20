import AppKit
import SwiftUI

/// 메인 윈도우를 AppKit으로 직접 관리한다.
/// 닫아도 윈도우를 해제하지 않고 숨겨두기 때문에 메뉴 막대의 "앱 열기"로 언제든 다시 열 수 있다.
@MainActor
final class MainWindowController: NSObject, ObservableObject, NSWindowDelegate {
    private var window: NSWindow?
    private let model: CreditsViewModel
    private let settings: AppSettings

    init(model: CreditsViewModel, settings: AppSettings) {
        self.model = model
        self.settings = settings
        super.init()
    }

    func showMainWindow() {
        if window == nil {
            createWindow()
        }
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }

    private func createWindow() {
        let hosting = NSHostingController(rootView: ContentView(model: model, settings: settings))
        let window = NSWindow(contentViewController: hosting)
        window.title = "OpenRouter 크레딧"
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
        window.isReleasedWhenClosed = false
        window.setContentSize(NSSize(width: 480, height: 720))
        window.contentMinSize = NSSize(width: 420, height: 520)
        window.appearance = NSAppearance(named: .darkAqua)
        window.backgroundColor = NSColor(red: 0.043, green: 0.051, blue: 0.055, alpha: 1)
        window.titlebarAppearsTransparent = true
        window.center()
        window.delegate = self
        self.window = window
    }
}
