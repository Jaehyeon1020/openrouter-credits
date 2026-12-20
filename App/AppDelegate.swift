import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    /// 로그인 항목으로 실행됐는지 여부 (이 경우 메인 윈도우를 자동으로 열지 않는다)
    static var launchedAsLoginItem = false

    // FourCharCode 상수: 'oapp' (kAEOpenApplication), 'prdt' (keyAEPropData), 'logi' (kAELaunchedAsLogInItem)
    private let openApplicationEvent: UInt32 = 0x6F617070
    private let propDataKeyword: UInt32 = 0x70726474
    private let launchedAsLoginItemCode: UInt32 = 0x6C6F6769

    func applicationWillFinishLaunching(_ notification: Notification) {
        guard let event = NSAppleEventManager.shared().currentAppleEvent,
              event.eventID == openApplicationEvent,
              let param = event.paramDescriptor(forKeyword: AEKeyword(propDataKeyword)),
              param.enumCodeValue == launchedAsLoginItemCode else { return }
        Self.launchedAsLoginItem = true
    }
}
