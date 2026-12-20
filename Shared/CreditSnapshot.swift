import Foundation

/// OpenRouter에서 한 번 가져온 크레딧 스냅샷. 앱과 위젯이 App Group 저장소로 공유한다.
struct CreditSnapshot: Codable, Equatable, Sendable {
    enum Source: String, Codable, Sendable {
        /// `GET /credits` — 계정 전체 잔액 (Management key 필요)
        case account
        /// `GET /key` — 이 API 키에 걸린 한도/사용량
        case key
    }

    var source: Source
    var remaining: Double?
    /// account: 총 충전 금액
    var totalCredits: Double?
    /// account: 총 사용 금액
    var totalUsage: Double?
    /// key: 이 키의 누적 사용 금액
    var keyUsage: Double?
    /// key: 이 키의 한도 (nil이면 무제한)
    var keyLimit: Double?
    var keyLabel: String?
    var fetchedAt: Date

    static let placeholder = CreditSnapshot(
        source: .account,
        remaining: 42.50,
        totalCredits: 50,
        totalUsage: 7.5,
        keyUsage: nil,
        keyLimit: nil,
        keyLabel: nil,
        fetchedAt: .now
    )
}

extension CreditSnapshot {
    var remainingText: String {
        guard let remaining else { return "—" }
        return CreditFormat.usd(remaining)
    }

    var isNegative: Bool {
        (remaining ?? 0) < 0
    }
}

enum CreditFormat {
    static func usd(_ value: Double) -> String {
        let magnitude = abs(value)
        if magnitude > 0 && magnitude < 0.01 {
            return String(format: "$%.4f", value)
        }
        return String(format: "$%.2f", value)
    }
}
