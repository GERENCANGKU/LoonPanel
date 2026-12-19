import WidgetKit
import SwiftUI

struct PanelEntry: TimelineEntry {
    var date: Date
    var data: PanelData?
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> PanelEntry {
        PanelEntry(date: Date(), data: Store.load())
    }
    func getSnapshot(in context: Context, completion: @escaping (PanelEntry) -> Void) {
        completion(PanelEntry(date: Date(), data: Store.load()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<PanelEntry>) -> Void) {
        Task {
            let cached = Store.load()
            let stale = cached == nil || Date().timeIntervalSince(cached!.updatedAt) > 1800
            let data = stale ? await Fetcher.fetchAll(previous: cached) : cached
            let next = Date().addingTimeInterval(1800)
            completion(Timeline(entries: [PanelEntry(date: Date(), data: data)], policy: .after(next)))
        }
    }
}

struct MediumView: View {
    var data: PanelData
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            MediumHeaderView(data: data, mask: Store.maskIP, compact: true)
            HStack(alignment: .top, spacing: 12) {
                VStack(spacing: 4) {
                    IPBadge(ip: data.localV4, v6: false, mask: Store.maskIP)
                    IPBadge(ip: data.localV6, v6: true, mask: Store.maskIP)
                }
                .frame(maxWidth: .infinity)
                VStack(spacing: 4) {
                    IPBadge(ip: data.nodeV4, v6: false, mask: Store.maskIP)
                    IPBadge(ip: data.nodeV6, v6: true, mask: Store.maskIP)
                }
                .frame(maxWidth: .infinity)
            }
            Text("风险检测")
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.secondary)
            HStack(alignment: .top, spacing: 14) {
                let risks = data.risks.isEmpty ? RiskItem.placeholders : data.risks
                VStack(spacing: 2) {
                    ForEach(Array(risks.prefix(4))) { RiskRow(item: $0) }
                }
                .frame(maxWidth: .infinity)
                VStack(spacing: 2) {
                    ForEach(Array(risks.dropFirst(4))) { RiskRow(item: $0) }
                }
                .frame(maxWidth: .infinity)
            }
            Spacer(minLength: 0)
        }
    }
}

struct LargeView: View {
    var data: PanelData
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            LargeHeaderView(data: data, mask: Store.maskIP, compact: true)
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("AI 检测").font(.system(size: 12, weight: .semibold))
                        Spacer()
                        Text("\(data.aiOk)/\(data.ai.count)")
                            .font(.system(size: 10)).foregroundColor(.secondary)
                    }
                    ForEach(data.ai) { ServicePill(item: $0) }
                }
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .padding(8)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("流媒体").font(.system(size: 12, weight: .semibold))
                        Spacer()
                        Text("\(data.streamOk)/\(data.stream.count)")
                            .font(.system(size: 10)).foregroundColor(.secondary)
                    }
                    ServiceGrid(items: data.stream, columns: 2, spacing: 5)
                }
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .padding(8)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            Spacer(minLength: 0)
        }
    }
}

struct LoonPanelWidgetView: View {
    @Environment(\.widgetFamily) private var family
    var entry: PanelEntry
    var body: some View {
        Group {
            if let data = entry.data {
                if family == .systemLarge {
                    LargeView(data: data)
                } else {
                    MediumView(data: data)
                }
            } else {
                Text("打开 App 刷新")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
            }
        }
        .padding(12)
        .containerBackground(.background, for: .widget)
    }
}

@main
struct LoonPanelWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "LoonPanelWidget", provider: Provider()) { entry in
            LoonPanelWidgetView(entry: entry)
        }
        .configurationDisplayName("LoonPanel")
        .description("出口 IP、风险检测与服务可用情况")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}
