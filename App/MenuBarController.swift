import AppKit
import SwiftUI
import Combine

/// AppKit `NSStatusItem` 기반 메뉴 막대 컨트롤러.
/// SwiftUI `MenuBarExtra`와 달리 메뉴 막대 제목의 폰트(굵기·자간)를 직접 제어할 수 있다.
@MainActor
final class MenuBarController: NSObject, ObservableObject {
    private var statusItem: NSStatusItem?
    private let popover = NSPopover()
    private let model: CreditsViewModel
    private let settings: AppSettings
    private let onOpenApp: () -> Void
    private var cancellables = Set<AnyCancellable>()

    init(model: CreditsViewModel, settings: AppSettings, onOpenApp: @escaping () -> Void) {
        self.model = model
        self.settings = settings
        self.onOpenApp = onOpenApp
        super.init()
        observeModel()
        observeSettings()
        updateVisibility(settings.showInMenuBar)
    }

    // MARK: - Setup

    private var titleFont: NSFont {
        NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .bold)
    }

    private func observeModel() {
        model.$snapshot
            .receive(on: RunLoop.main)
            .sink { [weak self] snapshot in
                self?.updateTitle(snapshot)
            }
            .store(in: &cancellables)
    }

    private func observeSettings() {
        settings.$showInMenuBar
            .receive(on: RunLoop.main)
            .sink { [weak self] visible in
                self?.updateVisibility(visible)
            }
            .store(in: &cancellables)
    }

    private func updateVisibility(_ visible: Bool) {
        if visible {
            createStatusItemIfNeeded()
        } else if let item = statusItem {
            if popover.isShown {
                popover.performClose(nil)
            }
            NSStatusBar.system.removeStatusItem(item)
            statusItem = nil
        }
    }

    private func createStatusItemIfNeeded() {
        guard statusItem == nil else { return }
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = item.button {
            button.target = self
            button.action = #selector(togglePopover(_:))
            button.imagePosition = .noImage
            button.font = titleFont
            button.toolTip = "OpenRouter 잔액"
            button.setAccessibilityLabel("OpenRouter 잔액")
        }
        statusItem = item
        updateTitle(model.snapshot)
    }

    private func updateTitle(_ snapshot: CreditSnapshot?) {
        guard let button = statusItem?.button else { return }
        let text = snapshot?.remainingText ?? "$—"
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center

        button.attributedTitle = NSAttributedString(
            string: text,
            attributes: [
                .font: titleFont,
                .foregroundColor: NSColor.labelColor,
                .paragraphStyle: paragraph,
            ]
        )
    }

    // MARK: - Popover

    @objc private func togglePopover(_ sender: Any?) {
        guard let button = statusItem?.button else { return }
        if popover.isShown {
            popover.performClose(sender)
        } else {
            showPopover(from: button)
        }
    }

    private func showPopover(from button: NSStatusBarButton) {
        if popover.contentViewController == nil {
            let view = MenuBarView(model: model, onOpenApp: { [weak self] in
                self?.closePopover()
                self?.onOpenApp()
            })
            let hosting = NSHostingController(rootView: view)
            hosting.sizingOptions = [.preferredContentSize]
            popover.contentViewController = hosting
            popover.contentSize = NSSize(width: 260, height: 184)
            popover.behavior = .transient
            popover.animates = false
        }
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
        NSApp.activate()
    }

    func closePopover() {
        popover.performClose(nil)
    }
}
