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
            let stale = cached == nil || Date().timeIntervalSince(cached!.updatedAt) > 300
            let data = stale ? await Fetcher.fetchAll(previous: cached) : cached
            let next = Date().addingTimeInterval(900)
            completion(Timeline(entries: [PanelEntry(date: Date(), data: data)], policy: .after(next)))
        }
    }
}

// 按设计尺寸排版，再用 GeometryReader 等比缩放塞进组件实际尺寸，
// 保证任何机型上全部内容完整显示、不截断。
struct ScaledToFit<Content: View>: View {
    var design: CGSize
    @ViewBuilder var content: Content
    var body: some View {
        GeometryReader { geo in
            let scale = min(geo.size.width / design.width,
                            geo.size.height / design.height)
            content
                .frame(width: design.width, height: design.height)
                .scaleEffect(scale)
                .frame(width: geo.size.width, height: geo.size.height)
        }
    }
}

// 小组件专用紧凑行：比 App 里矮一截，先把自然高度压进组件高度，缩放只做兜底。
struct WidgetIPBadge: View {
    var ip: String?
    var v6: Bool
    var mask: Bool
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: v6 ? "6.circle.fill" : "4.circle.fill")
                .font(.system(size: 9))
            Text(ip == nil ? (v6 ? "无 IPv6" : "—") : maskedIP(ip, mask: mask))
                .font(.system(size: 11))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Spacer()
        }
        .foregroundColor(.white)
        .padding(.horizontal, 7)
        .frame(maxWidth: .infinity)
        .frame(height: 18)
        .background(ip == nil ? Color.gray : Color(red: 0.20, green: 0.78, blue: 0.35))
        .clipShape(Capsule())
    }
}

struct WidgetRiskRow: View {
    var item: RiskItem
    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: item.level == 0 ? "checkmark.shield.fill"
                  : item.level == 3 ? "xmark.shield.fill"
                  : item.level == 4 ? "shield.fill" : "exclamationmark.shield.fill")
                .font(.system(size: 10))
                .foregroundColor(item.color)
            Text(item.name)
                .font(.system(size: 11, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity, alignment: .leading)
            Pill(text: item.text, color: item.color, fontSize: 10, width: 68, height: 18)
        }
        .frame(height: 18)
    }
}

struct WidgetServicePill: View {
    var item: ServiceItem
    var body: some View {
        HStack(spacing: 4) {
            // 复用 ServicePill 的图标映射，只缩小尺寸
            if let brand = BrandIcons.image(for: ServicePill(item: item).iconKey) {
                Image(uiImage: brand)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 18, height: 18)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.white.opacity(0.18))
                        .frame(width: 18, height: 18)
                    Image(systemName: ServicePill(item: item).iconName)
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(.white)
                }
            }
            Text(item.name)
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.55)
                .padding(.horizontal, 4)
                .frame(width: 72, height: 23)
                .background(item.color)
                .clipShape(Capsule())
        }
        .frame(maxWidth: .infinity)
        .frame(height: 23)
    }
}

struct MediumView: View {
    var data: PanelData
    var body: some View {
        GeometryReader { geo in
            VStack(alignment: .leading, spacing: 4) {
                MediumHeaderView(data: data, mask: Store.maskIP, compact: true)
                Spacer(minLength: 2)
                HStack(alignment: .top, spacing: 12) {
                    VStack(spacing: 3) {
                        WidgetIPBadge(ip: data.localV4, v6: false, mask: Store.maskIP)
                        WidgetIPBadge(ip: data.localV6, v6: true, mask: Store.maskIP)
                    }
                    .frame(maxWidth: .infinity)
                    VStack(spacing: 3) {
                        WidgetIPBadge(ip: data.nodeV4, v6: false, mask: Store.maskIP)
                        WidgetIPBadge(ip: data.nodeV6, v6: true, mask: Store.maskIP)
                    }
                    .frame(maxWidth: .infinity)
                }
                Spacer(minLength: 2)
                HStack(alignment: .top, spacing: 14) {
                    let risks = data.risks.isEmpty ? RiskItem.placeholders : data.risks
                    VStack(spacing: 2) {
                        ForEach(Array(risks.prefix(4))) { WidgetRiskRow(item: $0) }
                    }
                    .frame(maxWidth: .infinity)
                    VStack(spacing: 2) {
                        ForEach(Array(risks.dropFirst(4))) { WidgetRiskRow(item: $0) }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(8)
            .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
        }
    }
}

struct LargeView: View {
    var data: PanelData
    var body: some View {
        // 两栏等高对齐：标题同高、首行同高，流媒体行距拉开，
        // 使 6 行与 AI 9 行占同一内容高度，末行底部对齐、面板底部对齐。
        let titleHeight: CGFloat = 16
        let titleGap: CGFloat = 6
        let rowHeight: CGFloat = 23
        let aiSpacing: CGFloat = 5
        let aiRows = max(1, data.ai.count)
        let streamRows = max(1, (data.stream.count + 1) / 2)
        let contentHeight = CGFloat(aiRows) * rowHeight
            + CGFloat(aiRows - 1) * aiSpacing
        let streamSpacing = streamRows > 1
            ? (contentHeight - CGFloat(streamRows) * rowHeight) / CGFloat(streamRows - 1)
            : 0
        let panelHeight = 8 + titleHeight + titleGap + contentHeight + 8
        return GeometryReader { geo in
            VStack(alignment: .leading, spacing: 8) {
                LargeHeaderView(data: data, mask: Store.maskIP, compact: true)
                HStack(alignment: .top, spacing: 8) {
                    VStack(alignment: .leading, spacing: titleGap) {
                        HStack {
                            Text("AI 检测").font(.system(size: 12, weight: .semibold))
                            Spacer()
                            Text("\(data.aiOk)/\(data.ai.count)")
                                .font(.system(size: 10)).foregroundColor(.secondary)
                        }
                        .frame(height: titleHeight)
                        VStack(spacing: aiSpacing) {
                            ForEach(data.ai) { WidgetServicePill(item: $0) }
                        }
                        .frame(height: contentHeight, alignment: .top)
                    }
                    .padding(8)
                    .frame(width: 132, height: panelHeight, alignment: .topLeading)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                    VStack(alignment: .leading, spacing: titleGap) {
                        HStack {
                            Text("流媒体").font(.system(size: 12, weight: .semibold))
                            Spacer()
                            Text("\(data.streamOk)/\(data.stream.count)")
                                .font(.system(size: 10)).foregroundColor(.secondary)
                        }
                        .frame(height: titleHeight)
                        VStack(spacing: streamSpacing) {
                            ForEach(Array(stride(from: 0, to: data.stream.count, by: 2)), id: \.self) { i in
                                HStack(spacing: 5) {
                                    WidgetServicePill(item: data.stream[i])
                                    if i + 1 < data.stream.count {
                                        WidgetServicePill(item: data.stream[i + 1])
                                    } else {
                                        Color.clear.frame(maxWidth: .infinity).frame(height: rowHeight)
                                    }
                                }
                                .frame(height: rowHeight)
                            }
                        }
                        .frame(height: contentHeight, alignment: .top)
                    }
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                    .frame(height: panelHeight, alignment: .topLeading)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
            .padding(12)
            .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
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
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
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
