import Foundation

/// App Group의 UserDefaults를 통해 앱 ↔ 위젯이 마지막 스냅샷을 공유한다.
struct SharedStore {
    private static let snapshotKey = "creditSnapshot.v1"

    private let defaults: UserDefaults

    init(suiteName: String = AppConfig.appGroupID) {
        if let shared = UserDefaults(suiteName: suiteName) {
            self.defaults = shared
        } else {
            self.defaults = .standard
        }
    }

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
}
