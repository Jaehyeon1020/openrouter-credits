import Foundation
import Security

enum AppConfig {
    static let baseAppGroupID = "group.dev.jaehyeon.openroutercredits"
    static let keychainService = "dev.jaehyeon.openroutercredits.apikey"
    static let keychainAccount = "openrouter-api-key"
    static let widgetKind = "OpenRouterCreditsWidget"
    static let mainWindowID = "main"

    /// 앱과 위젯이 공유하는 App Group ID.
    /// iOS는 `group.<id>`, macOS는 팀 ID 접두사가 붙은 `<TEAMID>.group.<id>` 형식이어야 한다.
    /// Info.plist의 `AppGroupIdentifier`(빌드 시 `$(APP_GROUP_ID)`로 확장)를 우선 사용하고,
    /// 펼쳐지지 않았으면 런타임에 macOS 팀 ID로 직접 구성한다.
    static var appGroupID: String {
        if let configured = infoString("AppGroupIdentifier"), !configured.contains("$(") {
            return configured
        }
        #if os(macOS)
        if let teamID = macOSTeamID {
            return "\(teamID).\(baseAppGroupID)"
        }
        #endif
        return baseAppGroupID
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

    #if os(macOS)
    /// 현재 실행 중인 코드 서명의 Team ID (예: "ABCDE12345"). 서명 팀이 없으면 nil.
    private static let macOSTeamID: String? = {
        var code: SecCode?
        guard SecCodeCopySelf([], &code) == errSecSuccess, let code else { return nil }

        var staticCode: SecStaticCode?
        guard SecCodeCopyStaticCode(code, [], &staticCode) == errSecSuccess, let staticCode else { return nil }

        var info: CFDictionary?
        guard SecCodeCopySigningInformation(staticCode, SecCSFlags(rawValue: kSecCSSigningInformation), &info) == errSecSuccess,
              let dictionary = info as? [String: Any] else { return nil }

        return dictionary[kSecCodeInfoTeamIdentifier as String] as? String
    }()
    #endif
}
