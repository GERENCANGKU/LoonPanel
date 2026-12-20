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


// MARK: - 订阅流量小组件（中号）

struct SubEntry: TimelineEntry {
    var date: Date
    var subs: [SubInfo]
}

struct SubProvider: TimelineProvider {
    func cachedSubs() -> [SubInfo] {
        Store.loadSubConfigs()
            .filter { !$0.url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .map { cfg in
                Store.loadSubInfo(url: cfg.url.trimmingCharacters(in: .whitespacesAndNewlines))
                    ?? SubInfo(name: cfg.name.isEmpty ? "订阅" : cfg.name)
            }
    }
    func placeholder(in context: Context) -> SubEntry {
        SubEntry(date: Date(), subs: cachedSubs())
    }
    func getSnapshot(in context: Context, completion: @escaping (SubEntry) -> Void) {
        completion(SubEntry(date: Date(), subs: cachedSubs()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<SubEntry>) -> Void) {
        Task {
            let configs = Store.loadSubConfigs()
                .filter { !$0.url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            var subs = cachedSubs()
            let stale = subs.isEmpty || subs.contains {
                !$0.ok || Date().timeIntervalSince($0.updatedAt) > 1800
            }
            if stale && !configs.isEmpty {
                // 并行刷新各订阅，单个失败保留缓存卡片
                let fetched = await withTaskGroup(of: (Int, SubInfo).self) { group in
                    for (i, cfg) in configs.enumerated() {
                        group.addTask { (i, await Fetcher.subInfo(config: cfg)) }
                    }
                    var out: [(Int, SubInfo)] = []
                    for await item in group { out.append(item) }
                    return out.sorted { $0.0 < $1.0 }.map { $0.1 }
                }
                if fetched.contains(where: { $0.ok }) { subs = fetched }
            }
            let next = Date().addingTimeInterval(1800)
            completion(Timeline(entries: [SubEntry(date: Date(), subs: subs)], policy: .after(next)))
        }
    }
}

struct SubWidgetCard: View {
    var sub: SubInfo
    var color: Color
    var side: CGFloat
    // 4 个订阅时卡边变小，字号/行高随卡边缩放，内容不溢出
    var k: CGFloat { min(1, side / 99) }
    var body: some View {
        VStack(alignment: .leading, spacing: 3 * k) {
            HStack(spacing: 4) {
                Circle().fill(color).frame(width: 6, height: 6)
                Text(sub.name.isEmpty ? "订阅" : sub.name)
                    .font(.system(size: 11 * k, weight: .semibold))
                    .foregroundColor(.white)
                    .lineLimit(1).minimumScaleFactor(0.7)
            }
            .frame(height: 13 * k)
            if sub.ok {
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(remainingNumber)
                        .font(.system(size: 18 * k, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(1).minimumScaleFactor(0.55)
                    Text(remainingUnit)
                        .font(.system(size: 10 * k, weight: .semibold))
                        .foregroundColor(.white.opacity(0.75))
                    Spacer(minLength: 0)
                    Text(sub.total > 0 ? "\(Int((sub.remainRatio * 100).rounded()))%" : "")
                        .font(.system(size: 11 * k, weight: .bold))
                        .foregroundColor(color)
                        .lineLimit(1).fixedSize(horizontal: true, vertical: false)
                }
                .frame(height: 21 * k)
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.12))
                        Capsule().fill(color)
                            .frame(width: geo.size.width * CGFloat(sub.remainRatio))
                    }
                }
                .frame(height: max(3, 4 * k))
                Text("今日 \(sub.todayUsed >= 0 ? formatBytes(sub.todayUsed) : "--")")
                    .font(.system(size: 10 * k))
                    .foregroundColor(.white.opacity(0.85))
                    .lineLimit(1).minimumScaleFactor(0.6)
                    .frame(height: 12 * k, alignment: .leading)
                Text(expireText)
                    .font(.system(size: 10.5 * k))
                    .foregroundColor(.white.opacity(0.65))
                    .lineLimit(1).minimumScaleFactor(0.65)
                    .frame(height: 12 * k, alignment: .leading)
            } else {
                Text("未获取到流量")
                    .font(.system(size: 11 * k))
                    .foregroundColor(.orange)
                    .lineLimit(2)
                Spacer(minLength: 0)
            }
        }
        .padding(7 * k)
        .frame(width: side, height: side, alignment: .topLeading)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    var remainingNumber: String {
        if sub.total <= 0 { return "不限" }
        let parts = formatBytes(sub.remaining).split(separator: " ")
        return parts.first.map(String.init) ?? "0"
    }
    var remainingUnit: String {
        if sub.total <= 0 { return "量" }
        let parts = formatBytes(sub.remaining).split(separator: " ")
        return parts.count > 1 ? String(parts[1]) : ""
    }
    var expireText: String {
        guard sub.expire > 0 else { return "长期有效" }
        let seconds = Double(sub.expire) - Date().timeIntervalSince1970
        if seconds <= 0 { return "已到期" }
        if seconds < 86400 { return "到期 \(max(1, Int(ceil(seconds / 3600)))) 小时" }
        return "\(Int(seconds / 86400)) 天后到期"
    }
}

struct SubWidgetView: View {
    var entry: SubEntry
    var body: some View {
        GeometryReader { geo in
            let subs = Array(entry.subs.prefix(4))
            let cols = max(1, subs.count)
            let spacing: CGFloat = 8
            let colW = (geo.size.width - 20 - spacing * CGFloat(cols - 1)) / CGFloat(cols)
            let availH = geo.size.height - 16 - 18 - 6
            let side = max(60, min(colW, availH))
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 5) {
                    Image(systemName: "chart.pie.fill")
                        .font(.system(size: 12))
                        .foregroundColor(Color(red: 0.75, green: 0.35, blue: 0.95))
                    Text("订阅流量")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                    Spacer()
                    if let latest = subs.map({ $0.updatedAt }).max() {
                        HStack(spacing: 4) {
                            Circle().fill(Color.orange).frame(width: 5, height: 5)
                            Text("更新 \(timeText(latest))")
                                .font(.system(size: 10))
                                .foregroundColor(.white.opacity(0.65))
                        }
                    }
                }
                .frame(height: 18)
                if subs.isEmpty {
                    Text("还没有填写订阅，打开 App 在设置里填写订阅链接。")
                        .font(.system(size: 12))
                        .foregroundColor(.white.opacity(0.85))
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                } else {
                    HStack(alignment: .top, spacing: spacing) {
                        ForEach(Array(subs.enumerated()), id: \.offset) { i, sub in
                            SubWidgetCard(sub: sub, color: subColor(i), side: side)
                        }
                        if subs.count < 3 {
                            Spacer(minLength: 0)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
        }
        .containerBackground(for: .widget) {
            LinearGradient(colors: [Color(red: 0.10, green: 0.06, blue: 0.20),
                                    Color(red: 0.04, green: 0.08, blue: 0.19),
                                    Color(red: 0.02, green: 0.07, blue: 0.05)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
    func subColor(_ index: Int) -> Color {
        let palette = [Color(red: 0.75, green: 0.35, blue: 0.95),
                       Color(red: 0.04, green: 0.52, blue: 1.0),
                       Color(red: 0.19, green: 0.82, blue: 0.35),
                       Color(red: 1.0, green: 0.62, blue: 0.04)]
        return palette[index % palette.count]
    }
    func timeText(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "MM-dd HH:mm"
        return f.string(from: date)
    }
}

struct SubWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "LoonPanelSubWidget", provider: SubProvider()) { entry in
            SubWidgetView(entry: entry)
        }
        .configurationDisplayName("订阅流量")
        .description("订阅剩余流量、百分比与到期")
        .supportedFamilies([.systemMedium])
        .contentMarginsDisabled()
    }
}

@main
struct LoonPanelWidgets: WidgetBundle {
    var body: some Widget {
        LoonPanelWidget()
        SubWidget()
    }
}
