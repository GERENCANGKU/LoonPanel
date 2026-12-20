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
    var height: CGFloat = 18
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: v6 ? "6.circle.fill" : "4.circle.fill")
                .font(.system(size: 9))
            Text(ip == nil ? (v6 ? "无 IPv6" : "—") : maskedIP(ip, mask: mask))
                .font(.system(size: min(11, height - 5)))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Spacer()
        }
        .foregroundColor(.white)
        .padding(.horizontal, 7)
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .background(ip == nil ? Color.gray : Color(red: 0.20, green: 0.78, blue: 0.35))
        .clipShape(Capsule())
    }
}

struct WidgetRiskRow: View {
    var item: RiskItem
    var height: CGFloat = 18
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
            Pill(text: item.text, color: item.color, fontSize: min(10, height - 6), width: 68, height: height)
        }
        .frame(height: height)
    }
}

struct WidgetServicePill: View {
    var item: ServiceItem
    var height: CGFloat = 23
    var pillWidth: CGFloat = 72
    var body: some View {
        HStack(spacing: 4) {
            // 复用 ServicePill 的图标映射，只缩小尺寸
            if let brand = BrandIcons.image(for: ServicePill(item: item).iconKey) {
                Image(uiImage: brand)
                    .resizable()
                    .scaledToFit()
                    .frame(width: min(18, height - 2), height: min(18, height - 2))
                    .clipShape(RoundedRectangle(cornerRadius: 4))
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.white.opacity(0.18))
                        .frame(width: min(18, height - 2), height: min(18, height - 2))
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
                .frame(width: pillWidth, height: height)
                .background(item.color)
                .clipShape(Capsule())
        }
        .frame(height: height)
    }
}

struct MediumView: View {
    var data: PanelData
    var body: some View {
        GeometryReader { geo in
            // 精确计算：上下内边距 7+9 + 头部 48 + 段间距 3*2
            // 剩余高度分给双栈 2 行 + 风险 4 行（行距 3 / 2），刚好填满不截断
            let headerH: CGFloat = 48
            let avail = geo.size.height - 16 - headerH - 6 - 3 - 6
            let rowH = max(13, avail / 6)
            VStack(alignment: .leading, spacing: 3) {
                MediumHeaderView(data: data, mask: Store.maskIP, compact: true)
                    .frame(height: headerH, alignment: .top)
                    .clipped()
                HStack(alignment: .top, spacing: 12) {
                    VStack(spacing: 3) {
                        WidgetIPBadge(ip: data.localV4, v6: false, mask: Store.maskIP, height: rowH)
                        WidgetIPBadge(ip: data.localV6, v6: true, mask: Store.maskIP, height: rowH)
                    }
                    .frame(maxWidth: .infinity)
                    VStack(spacing: 3) {
                        WidgetIPBadge(ip: data.nodeV4, v6: false, mask: Store.maskIP, height: rowH)
                        WidgetIPBadge(ip: data.nodeV6, v6: true, mask: Store.maskIP, height: rowH)
                    }
                    .frame(maxWidth: .infinity)
                }
                HStack(alignment: .top, spacing: 14) {
                    let risks = data.risks.isEmpty ? RiskItem.placeholders : data.risks
                    VStack(spacing: 2) {
                        ForEach(Array(risks.prefix(4))) { WidgetRiskRow(item: $0, height: rowH) }
                    }
                    .frame(maxWidth: .infinity)
                    VStack(spacing: 2) {
                        ForEach(Array(risks.dropFirst(4))) { WidgetRiskRow(item: $0, height: rowH) }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.top, 7)
            .padding(.horizontal, 12)
            .padding(.bottom, 9)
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
        let aiSpacing: CGFloat = 3
        let aiRows = max(1, data.ai.count)
        let streamRows = max(1, (data.stream.count + 1) / 2)
        return GeometryReader { geo in
            // 精确计算：内边距 11*2 + 头部 76 + 段间距 8 = 面板可用高
            // 面板内边距 8*2 + 标题 16 + 间距 6，剩余分给 AI 行，刚好填满
            let headerH: CGFloat = 76
            let panelHeight = geo.size.height - 22 - headerH - 8
            let contentHeight = panelHeight - 16 - titleHeight - titleGap
            let rowHeight = max(16, (contentHeight - CGFloat(aiRows - 1) * aiSpacing) / CGFloat(aiRows))
            let streamSpacing = streamRows > 1
                ? (contentHeight - CGFloat(streamRows) * rowHeight) / CGFloat(streamRows - 1)
                : 0
            // 宽度精确计算：AI 面板占 39%，流媒体 pill 按剩余宽度反推，不溢出右栏
            let innerW = geo.size.width - 22
            let aiPanelW = innerW * 0.39
            let streamPanelW = innerW - aiPanelW - 8
            let iconW = min(18, rowHeight - 2) + 4
            let aiPillW = aiPanelW - 16 - iconW
            let streamPillW = (streamPanelW - 16 - 5) / 2 - iconW
            VStack(alignment: .leading, spacing: 8) {
                LargeHeaderView(data: data, mask: Store.maskIP, compact: true)
                    .frame(height: headerH, alignment: .top)
                    .clipped()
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
                            ForEach(data.ai) { WidgetServicePill(item: $0, height: rowHeight, pillWidth: aiPillW) }
                        }
                        .frame(height: contentHeight, alignment: .top)
                    }
                    .padding(8)
                    .frame(width: aiPanelW, height: panelHeight, alignment: .topLeading)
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
                                    WidgetServicePill(item: data.stream[i], height: rowHeight, pillWidth: streamPillW)
                                    if i + 1 < data.stream.count {
                                        WidgetServicePill(item: data.stream[i + 1], height: rowHeight, pillWidth: streamPillW)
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
                    .frame(width: streamPanelW, height: panelHeight, alignment: .topLeading)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
            .padding(11)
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
        .contentMarginsDisabled()
    }
}
