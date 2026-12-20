import Foundation
import ServiceManagement
import WidgetKit

@MainActor
final class AppSettings: ObservableObject {
    static let showInMenuBarKey = "showInMenuBar"

    /// 메뉴 막대에 잔액 표시 여부 (기본값 true)
    @Published var showInMenuBar: Bool {
        didSet {
            guard showInMenuBar != oldValue else { return }
            defaults.set(showInMenuBar, forKey: Self.showInMenuBarKey)
        }
    }

    /// 자동 업데이트 주기 (분, 1~1440). App Group 저장소에 저장되어 위젯과 공유된다.
    @Published var refreshIntervalMinutes: Int {
        didSet {
            let clamped = SharedStore.clampRefreshInterval(refreshIntervalMinutes)
            if clamped != refreshIntervalMinutes {
                refreshIntervalMinutes = clamped
                return
            }
            guard refreshIntervalMinutes != oldValue else { return }
            sharedStore.saveRefreshIntervalMinutes(refreshIntervalMinutes)
            WidgetCenter.shared.reloadTimelines(ofKind: AppConfig.widgetKind)
        }
    }

    /// 로그인 시 자동 실행 여부
    @Published private(set) var launchAtLogin: Bool
    @Published private(set) var loginItemError: String?

    private let defaults: UserDefaults
    private let sharedStore = SharedStore()

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if defaults.object(forKey: Self.showInMenuBarKey) == nil {
            self.showInMenuBar = true
        } else {
            self.showInMenuBar = defaults.bool(forKey: Self.showInMenuBarKey)
        }
        self.refreshIntervalMinutes = SharedStore().loadRefreshIntervalMinutes()
        self.launchAtLogin = SMAppService.mainApp.status == .enabled
        self.loginItemError = nil
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                if SMAppService.mainApp.status != .enabled {
                    try SMAppService.mainApp.register()
                }
            } else if SMAppService.mainApp.status != .notRegistered {
                try SMAppService.mainApp.unregister()
            }
            loginItemError = nil
        } catch {
            loginItemError = "로그인 항목 설정 실패: \(error.localizedDescription)"
        }
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }

    func refreshStatus() {
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }

    var loginItemStatusMessage: String? {
        if let loginItemError { return loginItemError }
        switch SMAppService.mainApp.status {
        case .enabled:
            return "로그인 항목이 등록되어 있습니다."
        case .requiresApproval:
            return "시스템 설정 > 일반 > 로그인 항목에서 승인이 필요합니다."
        case .notFound:
            return "앱을 /Applications 또는 ~/Applications에 둔 상태에서 다시 시도해 주세요."
        default:
            return nil
        }
    }
}
