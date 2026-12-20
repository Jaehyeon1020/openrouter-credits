import Foundation

enum AppConfig {
    static let defaultAppGroupID = "group.dev.jaehyeon.openroutercredits"
    static let keychainService = "dev.jaehyeon.openroutercredits.apikey"
    static let keychainAccount = "openrouter-api-key"
    static let widgetKind = "OpenRouterCreditsWidget"

    /// 앱과 위젯이 공유하는 App Group ID. Info.plist의 `AppGroupIdentifier`를 우선 사용한다.
    static var appGroupID: String {
        infoString("AppGroupIdentifier") ?? defaultAppGroupID
    }

    /// 키체인 공유 접근 그룹 (예: "ABCDE12345.group.dev.jaehyeon.openroutercredits").
    /// Info.plist에서 `$(AppIdentifierPrefix)`가 펼쳐지지 않았거나 비어 있으면 nil을 돌려준다.
    static var keychainAccessGroup: String? {
        guard let raw = infoString("KeychainAccessGroup"),
              !raw.isEmpty,
              !raw.contains("$(") else { return nil }
        return raw
    }

    private static func infoString(_ key: String) -> String? {
        guard let value = Bundle.main.object(forInfoDictionaryKey: key) as? String else { return nil }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
