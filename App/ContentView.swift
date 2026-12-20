import SwiftUI

struct ContentView: View {
    @StateObject private var model = CreditsViewModel()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                header
                balanceCard
                if let errorMessage = model.errorMessage {
                    errorBanner(errorMessage)
                }
                keySection
                footnote
            }
            .padding(24)
            .frame(maxWidth: 540, alignment: .leading)
        }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 520)
        #endif
        .task { model.refreshIfNeeded() }
    }

    // MARK: - Sections

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("OpenRouter 크레딧")
                .font(.largeTitle.bold())
            Text("남은 크레딧을 한눈에 확인하세요.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var balanceCard: some View {
        if let snapshot = model.snapshot {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Label(title(for: snapshot), systemImage: icon(for: snapshot))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                    Spacer()
                    if model.isLoading {
                        ProgressView()
                            .controlSize(.small)
                    }
                }

                Text(snapshot.remainingText)
                    .font(.system(size: 46, weight: .bold, design: .rounded))
                    .foregroundStyle(snapshot.isNegative ? Color.red : Color.primary)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)

                details(for: snapshot)

                Divider()

                HStack(spacing: 8) {
                    HStack(spacing: 4) {
                        Text("업데이트")
                        Text(snapshot.fetchedAt, style: .relative)
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)

                    Spacer()

                    Button {
                        Task { await model.refresh() }
                    } label: {
                        Label("새로고침", systemImage: "arrow.clockwise")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .disabled(model.isLoading)
                }
            }
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(.regularMaterial)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(.quaternary)
            )
        } else {
            emptyCard
        }
    }

    private var emptyCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: "key.horizontal.fill")
                .font(.title2)
                .foregroundStyle(.secondary)
            Text("아직 불러온 크레딧이 없습니다")
                .font(.headline)
            Text("아래에 OpenRouter API 키를 저장하면 잔여 크레딧을 가져옵니다.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if model.isLoading {
                ProgressView()
                    .controlSize(.small)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(.regularMaterial)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(.quaternary)
        )
    }

    private var keySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("API 키")
                .font(.headline)

            SecureField("sk-or-v1-… (Management API Key)", text: $model.apiKeyInput)
                .textFieldStyle(.roundedBorder)
                .onSubmit { model.saveKeyAndRefresh() }
                #if os(iOS)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                #endif

            HStack(spacing: 10) {
                Button("저장하고 조회") {
                    model.saveKeyAndRefresh()
                }
                .buttonStyle(.borderedProminent)
                .disabled(
                    model.apiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        || model.isLoading
                )

                if model.hasSavedKey {
                    Button("키 삭제", role: .destructive) {
                        model.deleteKey()
                    }
                    .buttonStyle(.bordered)
                }
            }

            if model.hasSavedKey {
                Label("키가 키체인에 저장되어 있습니다.", systemImage: "checkmark.seal.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var footnote: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("잔여 크레딧은 OpenRouter 공식 API에서 가져옵니다.")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("계정 전체 잔액은 Management API key(또는 조직 관리자·소유자가 만든 개인 키)에서만 조회됩니다. 일반 키는 그 키의 한도만 표시됩니다.")
                .font(.caption)
                .foregroundStyle(.secondary)
            Link("OpenRouter 키 설정 열기", destination: URL(string: "https://openrouter.ai/settings/keys")!)
                .font(.caption)
        }
    }

    // MARK: - Helpers

    private func title(for snapshot: CreditSnapshot) -> String {
        snapshot.source == .account ? "계정 잔여 크레딧" : "키 한도 잔여"
    }

    private func icon(for snapshot: CreditSnapshot) -> String {
        snapshot.source == .account ? "creditcard.fill" : "key.fill"
    }

    @ViewBuilder
    private func details(for snapshot: CreditSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            if snapshot.source == .account {
                if let total = snapshot.totalCredits {
                    detailRow("총 충전", CreditFormat.usd(total))
                }
                if let used = snapshot.totalUsage {
                    detailRow("총 사용", CreditFormat.usd(used))
                }
            } else {
                if let used = snapshot.keyUsage {
                    detailRow("이 키 누적 사용", CreditFormat.usd(used))
                }
                if let limit = snapshot.keyLimit {
                    detailRow("이 키 한도", CreditFormat.usd(limit))
                } else {
                    detailRow("이 키 한도", "제한 없음")
                }
                Text("이 키로는 계정 전체 잔액 조회 권한이 없어 키 한도만 표시합니다.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func detailRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .monospacedDigit()
        }
        .font(.footnote)
    }

    private func errorBanner(_ message: String) -> some View {
        Label(message, systemImage: "exclamationmark.triangle.fill")
            .font(.footnote)
            .foregroundStyle(.red)
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

#if DEBUG
struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
#endif
