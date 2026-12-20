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

    init() {
        snapshot = store.loadSnapshot()
        hasSavedKey = savedKey() != nil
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
            store.clearSnapshot()
            WidgetCenter.shared.reloadTimelines(ofKind: AppConfig.widgetKind)
        } catch {
            errorMessage = "키 삭제 실패: \(error.localizedDescription)"
        }
    }

    private func savedKey() -> String? {
        (try? keychain.read()).flatMap { $0 }
    }
}
