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
            let refresh = Calendar.current.date(byAdding: .minute, value: 30, to: .now)
                ?? .now.addingTimeInterval(30 * 60)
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
            LinearGradient(
                colors: [Color.accentColor.opacity(0.18), Color.clear],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    @ViewBuilder
    private func content(_ snapshot: CreditSnapshot) -> some View {
        switch family {
        case .systemMedium:
            HStack(alignment: .top, spacing: 16) {
                balance(snapshot)
                Spacer(minLength: 0)
                details(snapshot)
            }
        default:
            VStack(alignment: .leading, spacing: 6) {
                balance(snapshot)
                Spacer(minLength: 0)
                details(snapshot)
            }
        }
    }

    private func balance(_ snapshot: CreditSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Label(
                snapshot.source == .account ? "잔여 크레딧" : "키 한도 잔여",
                systemImage: snapshot.source == .account ? "creditcard.fill" : "key.fill"
            )
            .font(.caption2.weight(.medium))
            .foregroundStyle(.secondary)

            Text(snapshot.remainingText)
                .font(.system(size: family == .systemMedium ? 34 : 30, weight: .bold, design: .rounded))
                .minimumScaleFactor(0.6)
                .lineLimit(1)
                .foregroundStyle(snapshot.isNegative ? Color.red : Color.primary)
        }
    }

    @ViewBuilder
    private func details(_ snapshot: CreditSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            if snapshot.source == .account {
                if let used = snapshot.totalUsage {
                    Text("사용 \(CreditFormat.usd(used))")
                }
                if let total = snapshot.totalCredits {
                    Text("충전 \(CreditFormat.usd(total))")
                }
            } else {
                if let used = snapshot.keyUsage {
                    Text("사용 \(CreditFormat.usd(used))")
                }
                if let limit = snapshot.keyLimit {
                    Text("한도 \(CreditFormat.usd(limit))")
                }
                Text("키 한도 기준")
            }

            Text(snapshot.fetchedAt, style: .relative)
        }
        .font(.caption2)
        .foregroundStyle(.secondary)
        .monospacedDigit()
        .lineLimit(1)
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: "key.horizontal.fill")
                .font(.title3)
                .foregroundStyle(.secondary)
            Text("앱에서 API 키를\n설정해 주세요")
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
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
