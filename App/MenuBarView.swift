import SwiftUI
import AppKit

struct MenuBarView: View {
    @ObservedObject var model: CreditsViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center) {
                Text("OpenRouter")
                    .font(.system(size: 12, weight: .semibold))
                    .tracking(0.2)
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
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(OpenRouterTheme.secondaryText)
                            .padding(4)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help("새로고침")
                }
            }

            Text(model.menuBarText)
                .font(.system(size: 36, weight: .bold))
                .tracking(-1.2)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
                .foregroundStyle((model.snapshot?.isNegative ?? false) ? Color.red : OpenRouterTheme.primaryText)

            if let snapshot = model.snapshot {
                Text(snapshot.source == .account ? "Pay-as-you-go balance" : "API key balance")
                    .font(.system(size: 13))
                    .foregroundStyle(OpenRouterTheme.secondaryText)
            } else {
                Text("앱에서 API 키를 설정해 주세요.")
                    .font(.system(size: 13))
                    .foregroundStyle(OpenRouterTheme.secondaryText)
            }

            if let errorMessage = model.errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(Color.red)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Divider()
                .overlay(OpenRouterTheme.cardBorder)

            HStack {
                Button("앱 열기") {
                    openMainWindow()
                }
                .buttonStyle(.plain)
                .foregroundStyle(OpenRouterTheme.accent)

                Spacer()

                Button("종료") {
                    NSApp.terminate(nil)
                }
                .buttonStyle(.plain)
                .foregroundStyle(OpenRouterTheme.secondaryText)
            }
            .font(.system(size: 12, weight: .medium))
        }
        .padding(16)
        .frame(width: 260)
        .background(OpenRouterTheme.card)
        .preferredColorScheme(.dark)
    }

    private func openMainWindow() {
        NSApp.activate()
        if let window = NSApp.windows.first(where: { $0.styleMask.contains(.titled) && !($0 is NSPanel) }) {
            window.makeKeyAndOrderFront(nil)
        } else {
            NSApp.sendAction(#selector(NSApplication.newWindowForTab(_:)), to: nil, from: nil)
        }
    }
}
