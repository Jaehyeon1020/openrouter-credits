import SwiftUI
import WidgetKit

struct CreditsEntry: TimelineEntry {
    let date: Date
    let snapshot: CreditSnapshot?
}

struct CreditsProvider: TimelineProvider {
    func placeholder(in context: Context) -> CreditsEntry {
        CreditsEntry(date: .now, snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (CreditsEntry) -> Void) {
        let snapshot = SharedStore().loadSnapshot() ?? (context.isPreview ? .placeholder : nil)
        completion(CreditsEntry(date: .now, snapshot: snapshot))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CreditsEntry>) -> Void) {
        Task {
            let entry = await loadEntry()
            let refresh = Calendar.current.date(byAdding: .minute, value: 5, to: .now)
                ?? .now.addingTimeInterval(5 * 60)
            completion(Timeline(entries: [entry], policy: .after(refresh)))
        }
    }

    private func loadEntry() async -> CreditsEntry {
        let store = SharedStore()
        var snapshot = store.loadSnapshot()

        if let key = (try? KeychainStore().read()).flatMap({ $0 }), !key.isEmpty,
           let fresh = try? await OpenRouterClient().fetchSnapshot(apiKey: key) {
            snapshot = fresh
            store.saveSnapshot(fresh)
        }

        return CreditsEntry(date: .now, snapshot: snapshot)
    }
}

struct CreditsWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: AppConfig.widgetKind, provider: CreditsProvider()) { entry in
            CreditsWidgetView(entry: entry)
        }
        .configurationDisplayName("OpenRouter 잔여 크레딧")
        .description("OpenRouter 계정의 남은 크레딧을 보여줍니다.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct CreditsWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: CreditsEntry

    var body: some View {
        Group {
            if let snapshot = entry.snapshot {
                content(snapshot)
            } else {
                emptyState
            }
        }
        .containerBackground(for: .widget) {
            OpenRouterTheme.card
        }
    }

    // MARK: - Balance

    private func content(_ snapshot: CreditSnapshot) -> some View {
        ZStack {
            VStack(spacing: family == .systemMedium ? 6 : 3) {
                HStack(spacing: 4) {
                    Text("Total available")
                    Image(systemName: "info.circle")
                        .font(.system(size: family == .systemMedium ? 12 : 10))
                }
                .font(.system(size: family == .systemMedium ? 15 : 12, weight: .medium))
                .foregroundStyle(OpenRouterTheme.secondaryText)

                Text(snapshot.remainingText)
                    .font(.system(size: family == .systemMedium ? 50 : 38, weight: .bold))
                    .tracking(-1.2)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .foregroundStyle(snapshot.isNegative ? Color.red : OpenRouterTheme.primaryText)

                Text(subtitle(for: snapshot))
                    .font(.system(size: family == .systemMedium ? 15 : 11))
                    .foregroundStyle(OpenRouterTheme.secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            .padding(.horizontal, family == .systemMedium ? 24 : 8)

            brandLabel
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    private var brandLabel: some View {
        Text("OpenRouter")
            .font(.system(size: family == .systemMedium ? 12 : 11, weight: .semibold))
            .tracking(0.2)
            .foregroundStyle(OpenRouterTheme.primaryText.opacity(0.85))
    }

    private func subtitle(for snapshot: CreditSnapshot) -> String {
        snapshot.source == .account ? "Pay-as-you-go balance" : "API key balance"
    }

    // MARK: - Empty

    private var emptyState: some View {
        ZStack {
            VStack(spacing: 4) {
                Text("Total available")
                    .font(.system(size: family == .systemMedium ? 15 : 12, weight: .medium))
                    .foregroundStyle(OpenRouterTheme.secondaryText)

                Text("$—")
                    .font(.system(size: family == .systemMedium ? 50 : 38, weight: .bold))
                    .tracking(-1.2)
                    .foregroundStyle(OpenRouterTheme.primaryText)

                Text("Open the app to add your API key")
                    .font(.system(size: family == .systemMedium ? 15 : 10))
                    .foregroundStyle(OpenRouterTheme.secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            .padding(.horizontal, family == .systemMedium ? 24 : 8)

            brandLabel
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}

#if DEBUG
struct CreditsWidget_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            CreditsWidgetView(entry: CreditsEntry(date: .now, snapshot: .placeholder))
                .previewContext(WidgetPreviewContext(family: .systemSmall))
            CreditsWidgetView(entry: CreditsEntry(date: .now, snapshot: .placeholder))
                .previewContext(WidgetPreviewContext(family: .systemMedium))
        }
    }
}
#endif
