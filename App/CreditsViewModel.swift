import Foundation
import WidgetKit

@MainActor
final class CreditsViewModel: ObservableObject {
    @Published var apiKeyInput: String = ""
    @Published private(set) var hasSavedKey = false
    @Published private(set) var snapshot: CreditSnapshot?
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?

    private let keychain = KeychainStore()
    private let store = SharedStore()
    private let client = OpenRouterClient()
    private var refreshTimer: Timer?

    init() {
        snapshot = store.loadSnapshot()
        hasSavedKey = savedKey() != nil
        startAutoRefreshIfNeeded()
    }

    /// 메뉴 막대에 표시할 짧은 잔액 문자열.
    var menuBarText: String {
        snapshot?.remainingText ?? "$—"
    }

    func refreshIfNeeded() {
        guard hasSavedKey else { return }
        Task { await refresh() }
    }

    func saveKeyAndRefresh() {
        let trimmed = apiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            errorMessage = OpenRouterError.missingKey.errorDescription
            return
        }
        do {
            try keychain.save(trimmed)
            hasSavedKey = true
            apiKeyInput = ""
            errorMessage = nil
            startAutoRefreshIfNeeded()
            Task { await refresh() }
        } catch {
            errorMessage = "키 저장 실패: \(error.localizedDescription)"
        }
    }

    func refresh() async {
        guard !isLoading else { return }
        guard let key = savedKey(), !key.isEmpty else {
            hasSavedKey = false
            errorMessage = "저장된 API 키가 없습니다. 키를 입력해 주세요."
            return
        }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let fresh = try await client.fetchSnapshot(apiKey: key)
            snapshot = fresh
            store.saveSnapshot(fresh)
            WidgetCenter.shared.reloadTimelines(ofKind: AppConfig.widgetKind)
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    func deleteKey() {
        do {
            try keychain.delete()
            hasSavedKey = false
            snapshot = nil
            errorMessage = nil
            refreshTimer?.invalidate()
            refreshTimer = nil
            store.clearSnapshot()
            WidgetCenter.shared.reloadTimelines(ofKind: AppConfig.widgetKind)
        } catch {
            errorMessage = "키 삭제 실패: \(error.localizedDescription)"
        }
    }

    private func savedKey() -> String? {
        (try? keychain.read()).flatMap { $0 }
    }

    /// 메뉴 막대 잔액을 5분마다 자동 갱신한다.
    private func startAutoRefreshIfNeeded() {
        refreshTimer?.invalidate()
        refreshTimer = nil
        guard hasSavedKey else { return }
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 5 * 60, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                await self?.refresh()
            }
        }
    }
}
