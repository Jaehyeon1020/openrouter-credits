import Foundation

/// App Group의 UserDefaults를 통해 앱 ↔ 위젯이 마지막 스냅샷과 설정을 공유한다.
struct SharedStore {
    private static let snapshotKey = "creditSnapshot.v1"
    private static let refreshIntervalKey = "refreshIntervalMinutes.v1"

    static let defaultRefreshIntervalMinutes = 5
    static let refreshIntervalRange = 1...1440

    private let defaults: UserDefaults

    init(suiteName: String = AppConfig.appGroupID) {
        if let shared = UserDefaults(suiteName: suiteName) {
            self.defaults = shared
        } else {
            self.defaults = .standard
        }
    }

    // MARK: - Snapshot

    func loadSnapshot() -> CreditSnapshot? {
        guard let data = defaults.data(forKey: Self.snapshotKey) else { return nil }
        return try? JSONDecoder().decode(CreditSnapshot.self, from: data)
    }

    func saveSnapshot(_ snapshot: CreditSnapshot) {
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: Self.snapshotKey)
    }

    func clearSnapshot() {
        defaults.removeObject(forKey: Self.snapshotKey)
    }

    // MARK: - Refresh interval (minutes)

    func loadRefreshIntervalMinutes() -> Int {
        let stored = defaults.integer(forKey: Self.refreshIntervalKey)
        guard stored > 0 else { return Self.defaultRefreshIntervalMinutes }
        return Self.clampRefreshInterval(stored)
    }

    func saveRefreshIntervalMinutes(_ minutes: Int) {
        defaults.set(Self.clampRefreshInterval(minutes), forKey: Self.refreshIntervalKey)
    }

    static func clampRefreshInterval(_ minutes: Int) -> Int {
        min(max(minutes, refreshIntervalRange.lowerBound), refreshIntervalRange.upperBound)
    }
}
