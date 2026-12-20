import SwiftUI

struct ContentView: View {
    @ObservedObject var model: CreditsViewModel
    @ObservedObject var settings: AppSettings

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                header
                balanceCard
                if let errorMessage = model.errorMessage {
                    errorBanner(errorMessage)
                }
                keySection
                preferencesSection
                footnote
            }
            .padding(24)
            .frame(maxWidth: 540, alignment: .leading)
        }
        .background(OpenRouterTheme.background.ignoresSafeArea())
        .background(WindowConfigurator())
        .preferredColorScheme(.dark)
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 520)
        #endif
        .task { model.refreshIfNeeded() }
    }

    // MARK: - Sections

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("OpenRouter Credits")
                .font(.title.bold())
                .foregroundStyle(OpenRouterTheme.primaryText)
            Text("남은 크레딧을 한눈에 확인하세요.")
                .font(.subheadline)
                .foregroundStyle(OpenRouterTheme.secondaryText)
        }
    }

    @ViewBuilder
    private var balanceCard: some View {
        if let snapshot = model.snapshot {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .center) {
                    HStack(spacing: 5) {
                        Text("Total available")
                        Image(systemName: "info.circle")
                            .font(.system(size: 12))
                    }
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(OpenRouterTheme.secondaryText)

                    Spacer()

                    if model.isLoading {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Button {
                            Task { await model.refresh() }
                        } label: {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(OpenRouterTheme.secondaryText)
                                .padding(6)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .help("새로고침")
                    }
                }

                Text(snapshot.remainingText)
                    .font(.system(size: 54, weight: .bold))
                    .tracking(-2)
                    .foregroundStyle(snapshot.isNegative ? Color.red : OpenRouterTheme.primaryText)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)

                Text(subtitle(for: snapshot))
                    .font(.system(size: 16))
                    .foregroundStyle(OpenRouterTheme.secondaryText)
            }
            .padding(22)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(OpenRouterTheme.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(OpenRouterTheme.cardBorder, lineWidth: 1)
            )
        } else {
            emptyCard
        }
    }

    private var emptyCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 5) {
                Text("Total available")
                Image(systemName: "info.circle")
                    .font(.system(size: 12))
            }
            .font(.system(size: 15, weight: .medium))
            .foregroundStyle(OpenRouterTheme.secondaryText)

            Text("$—")
                .font(.system(size: 54, weight: .bold))
                .tracking(-2)
                .foregroundStyle(OpenRouterTheme.primaryText)

            Text("API 키를 저장하면 잔여 크레딧을 가져옵니다.")
                .font(.system(size: 16))
                .foregroundStyle(OpenRouterTheme.secondaryText)

            if model.isLoading {
                ProgressView()
                    .controlSize(.small)
            }
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(OpenRouterTheme.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(OpenRouterTheme.cardBorder, lineWidth: 1)
        )
    }

    private var keySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("API key")
                .font(.headline)
                .foregroundStyle(OpenRouterTheme.primaryText)

            SecureField("sk-or-v1-… (Management API Key)", text: $model.apiKeyInput)
                .textFieldStyle(.roundedBorder)
                .onSubmit { model.saveKeyAndRefresh() }

            HStack(spacing: 10) {
                Button("저장하고 조회") {
                    model.saveKeyAndRefresh()
                }
                .buttonStyle(.borderedProminent)
                .tint(OpenRouterTheme.accent)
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
                    .foregroundStyle(OpenRouterTheme.secondaryText)
            }
        }
    }

    private var preferencesSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("환경설정")
                .font(.headline)
                .foregroundStyle(OpenRouterTheme.primaryText)

            VStack(alignment: .leading, spacing: 14) {
                Toggle(isOn: $settings.showInMenuBar) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("메뉴 막대에 잔액 표시")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(OpenRouterTheme.primaryText)
                        Text("끄면 메뉴 막대에서 잔액이 사라집니다. 이 창에서 다시 켤 수 있습니다.")
                            .font(.caption)
                            .foregroundStyle(OpenRouterTheme.secondaryText)
                    }
                }
                .toggleStyle(.switch)
                .tint(OpenRouterTheme.accent)

                HStack(alignment: .center, spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("자동 업데이트 주기")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(OpenRouterTheme.primaryText)
                        Text("메뉴 막대와 위젯 잔액을 \(settings.refreshIntervalMinutes)분마다 새로 가져옵니다. (1–1440분)")
                            .font(.caption)
                            .foregroundStyle(OpenRouterTheme.secondaryText)
                    }

                    Spacer(minLength: 8)

                    TextField("5", value: $settings.refreshIntervalMinutes, format: .number.grouping(.never))
                        .textFieldStyle(.roundedBorder)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 64)

                    Text("분")
                        .font(.system(size: 13))
                        .foregroundStyle(OpenRouterTheme.secondaryText)
                }

                Toggle(isOn: Binding(
                    get: { settings.launchAtLogin },
                    set: { settings.setLaunchAtLogin($0) }
                )) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("로그인 시 자동 실행")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(OpenRouterTheme.primaryText)
                        Text("Mac에 로그인하면 메뉴 막대에 자동으로 나타납니다.")
                            .font(.caption)
                            .foregroundStyle(OpenRouterTheme.secondaryText)
                    }
                }
                .toggleStyle(.switch)
                .tint(OpenRouterTheme.accent)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(OpenRouterTheme.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(OpenRouterTheme.cardBorder, lineWidth: 1)
            )

            if let message = settings.loginItemStatusMessage {
                Text(message)
                    .font(.caption)
                    .foregroundStyle(settings.loginItemError == nil ? OpenRouterTheme.secondaryText : Color.red)
            }
        }
    }

    private var footnote: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("잔여 크레딧은 OpenRouter 공식 API에서 가져옵니다.")
                .font(.caption)
                .foregroundStyle(OpenRouterTheme.secondaryText)
            Text("계정 전체 잔액은 Management API key(또는 조직 관리자·소유자가 만든 개인 키)에서만 조회됩니다. 일반 키는 그 키의 한도만 표시됩니다.")
                .font(.caption)
                .foregroundStyle(OpenRouterTheme.secondaryText)
            Link("OpenRouter 키 설정 열기", destination: URL(string: "https://openrouter.ai/settings/keys")!)
                .font(.caption)
                .foregroundStyle(OpenRouterTheme.accent)
        }
    }

    // MARK: - Helpers

    private func subtitle(for snapshot: CreditSnapshot) -> String {
        snapshot.source == .account ? "Pay-as-you-go balance" : "API key balance"
    }

    private func errorBanner(_ message: String) -> some View {
        Label(message, systemImage: "exclamationmark.triangle.fill")
            .font(.footnote)
            .foregroundStyle(Color.red)
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.red.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

/// 메인 윈도우를 닫아도 NSWindow 객체가 해제되지 않게 해서 메뉴 막대의 "앱 열기"로 다시 열 수 있게 한다.
private struct WindowConfigurator: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            guard let window = view.window else { return }
            window.isReleasedWhenClosed = false
            // 로그인 항목으로 실행됐을 때는 메뉴 막대에만 조용히 상주한다.
            if AppDelegate.launchedAsLoginItem {
                window.close()
            }
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}

#if DEBUG
struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        let settings = AppSettings()
        return ContentView(model: CreditsViewModel(settings: settings), settings: settings)
    }
}
#endif
