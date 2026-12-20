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
                .font(.system(size: min(9.5, height - 5)))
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
            Pill(text: item.text, color: item.color, fontSize: min(9.5, height - 6), width: PillMetrics.width, height: height)
        }
        .frame(height: height)
    }
}

struct WidgetServicePill: View {
    var item: ServiceItem
    var height: CGFloat = 18
    var pillWidth: CGFloat = 72
    var body: some View {
        HStack(spacing: 4) {
            // 复用 ServicePill 的图标映射，只缩小尺寸
            if let brand = BrandIcons.image(for: ServicePill(item: item).iconKey) {
                Image(uiImage: brand)
                    .resizable()
                    .scaledToFit()
                    .frame(width: min(16, height - 2), height: min(16, height - 2))
                    .clipShape(RoundedRectangle(cornerRadius: 4))
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.primary.opacity(0.12))
                        .frame(width: min(16, height - 2), height: min(16, height - 2))
                    Image(systemName: ServicePill(item: item).iconName)
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(.primary)
                }
            }
            Text(item.name)
                .font(.system(size: 9, weight: .semibold))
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
        let aiRows = max(1, data.ai.count)
        let streamRows = max(1, (data.stream.count + 1) / 2)
        return GeometryReader { geo in
            // 精确计算：内边距 11*2 + 头部 76 + 段间距 8 = 面板可用高
            // 面板内边距 8*2 + 标题 16 + 间距 6，剩余分给 AI 行，刚好填满
            let headerH: CGFloat = 76
            let panelHeight = geo.size.height - 22 - headerH - 8
            let contentHeight = panelHeight - 16 - titleHeight - titleGap
            // pill 高度封顶 18，与中号对应；多余高度摊到行距，两栏仍等高对齐
            let rowHeight = min(18, max(14, (contentHeight - CGFloat(aiRows - 1) * 3) / CGFloat(aiRows)))
            let aiSpacing = aiRows > 1
                ? max(3, (contentHeight - CGFloat(aiRows) * rowHeight) / CGFloat(aiRows - 1))
                : 3
            let streamSpacing = streamRows > 1
                ? (contentHeight - CGFloat(streamRows) * rowHeight) / CGFloat(streamRows - 1)
                : 0
            // 宽度精确计算：AI 面板占 39%，流媒体 pill 按剩余宽度反推，不溢出右栏
            let innerW = geo.size.width - 22
            let aiPanelW = innerW * 0.39
            let streamPanelW = innerW - aiPanelW - 8
            let iconW = min(16, rowHeight - 2) + 4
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
    var diagnostics: String = ""
}

struct SubProvider: TimelineProvider {
    func cachedSubs() -> [SubInfo] {
        // 优先 App 写入的快照：4 个订阅时小组件自己读配置/抓取失败也不会变空白
        let snapshot = Store.loadSubWidgetSnapshot()
        if !snapshot.isEmpty { return snapshot }
        return Store.loadSubConfigs()
            .filter { !$0.url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .map { cfg in
                Store.loadSubInfo(url: cfg.url.trimmingCharacters(in: .whitespacesAndNewlines))
                    ?? SubInfo(name: cfg.name.isEmpty ? "订阅" : cfg.name)
            }
    }
    func placeholder(in context: Context) -> SubEntry {
        SubEntry(date: Date(), subs: cachedSubs(), diagnostics: Store.subWidgetDiagnostics())
    }
    func getSnapshot(in context: Context, completion: @escaping (SubEntry) -> Void) {
        completion(SubEntry(date: Date(), subs: cachedSubs(), diagnostics: Store.subWidgetDiagnostics()))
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
                if fetched.contains(where: { $0.ok }) {
                    // 逐项合并：抓失败的保留快照/缓存卡，绝不整表变空
                    subs = fetched.enumerated().map { i, item in
                        if item.ok { return item }
                        return i < subs.count ? subs[i] : item
                    }
                }
            }
            let next = Date().addingTimeInterval(1800)
            completion(Timeline(entries: [SubEntry(date: Date(), subs: subs, diagnostics: Store.subWidgetDiagnostics())], policy: .after(next)))
        }
    }
}

struct SubWidgetCard: View {
    var sub: SubInfo
    var color: Color
    var side: CGFloat
    var cardWidth: CGFloat? = nil
    var wide: Bool = false
    var gaugeMode: Bool = false
    @Environment(\.colorScheme) private var colorScheme
    var theme: SubTheme { SubTheme(colorScheme) }
    // 与 App 紧凑卡同一套内容：状态/剩余/进度条/7天柱状图+今日/预计/到期。
    // 2 个时卡边大、字号放大填满；4 个时卡边小、整体缩放压缩，柱状图保留不截断。
    var k: CGFloat { gaugeMode ? min(1.05, side / 118) : min(1.18, side / 99) }
    var body: some View {
        if wide && sub.ok {
            singleLayout
        } else {
            cardBody
        }
    }

    // 1 订阅小组件参考排版：左圆环+剩%，右白卡
    var singleLayout: some View {
        HStack(alignment: .center, spacing: 8) {
            VStack(spacing: 4) {
                ZStack {
                    Circle().stroke(color.opacity(0.22), lineWidth: 8)
                    Circle().trim(from: 0, to: max(0.001, sub.remainRatio))
                        .stroke(color, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                }
                .frame(width: 64, height: 64)
                Text("剩 \(Int((sub.remainRatio * 100).rounded()))%")
                    .font(.system(size: 11, weight: .semibold)).foregroundColor(color).lineLimit(1)
            }
            .frame(width: 74)
            VStack(alignment: .leading, spacing: 4) {
                Text("剩余流量").font(.system(size: 10)).foregroundColor(theme.secondary)
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text(remainingNumber).font(.system(size: 24, weight: .bold))
                        .foregroundColor(theme.primary).lineLimit(1).minimumScaleFactor(0.5).layoutPriority(1)
                    Text(remainingUnit).font(.system(size: 11, weight: .semibold))
                        .foregroundColor(theme.secondary).lineLimit(1)
                }
                HStack(alignment: .top, spacing: 6) {
                    singleStat("已用", formatBytes(sub.used))
                    singleStat("总量", sub.total > 0 ? formatBytes(sub.total) : "不限量")
                    singleStat("日均可用", dailyBudgetText)
                }
                Text(singleBottomLine).font(.system(size: 10))
                    .foregroundColor(sub.stale ? .orange : theme.secondary)
                    .lineLimit(1).minimumScaleFactor(0.55)
            }
            .padding(8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(theme.cardBG)
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .frame(width: cardWidth ?? side, height: side, alignment: .leading)
    }

    func singleStat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label).font(.system(size: 9)).foregroundColor(theme.secondary).lineLimit(1)
            Text(value).font(.system(size: 11, weight: .semibold))
                .foregroundColor(theme.primary).lineLimit(1).minimumScaleFactor(0.55)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    var singleBottomLine: String {
        var parts: [String] = [expireShort == "长期" ? "长期有效" : expireShort]
        if sub.nodeCount > 0 { parts.append("\(sub.nodeCount) 节点") }
        parts.append("今日 \(sub.todayUsed >= 0 ? formatBytes(sub.todayUsed) : "--")")
        if sub.stale { parts.append("缓存") }
        return parts.joined(separator: " · ")
    }

    var dailyBudgetText: String {
        var candidates: [Int] = []
        if let r = resetDays { candidates.append(max(1, r)) }
        if let e = expireDays, e > 0 { candidates.append(e) }
        guard let days = candidates.min(), sub.total > 0 else { return "--" }
        return formatBytes(sub.remaining / Int64(days))
    }

    // 2 订阅半圆仪表
    var gauge: some View {
        VStack(spacing: 0) {
            ZStack {
                Circle().trim(from: 0.5, to: 1.0)
                    .stroke(color.opacity(0.22), style: StrokeStyle(lineWidth: 8, lineCap: .round))
                Circle().trim(from: 0.5, to: 0.5 + 0.5 * max(0.001, sub.remainRatio))
                    .stroke(color, style: StrokeStyle(lineWidth: 8, lineCap: .round))
            }
            .frame(width: 52, height: 52)
            .frame(height: 30, alignment: .top)
            .clipped()
            Text("\(Int((sub.remainRatio * 100).rounded()))%")
                .font(.system(size: 11, weight: .bold)).foregroundColor(color).lineLimit(1)
        }
        .frame(width: 56)
    }

    var cardBody: some View {
        VStack(alignment: .leading, spacing: 2 * k) {
            HStack(spacing: 4) {
                Circle().fill(color).frame(width: 6, height: 6)
                Text(sub.name.isEmpty ? "订阅" : sub.name)
                    .font(.system(size: 11 * k, weight: .semibold))
                    .foregroundColor(theme.primary)
                    .lineLimit(1).minimumScaleFactor(0.65)
                Spacer(minLength: 0)
                if statusText != "正常" {
                    Text(statusText)
                        .font(.system(size: 10 * k, weight: .semibold))
                        .foregroundColor(statusColor)
                        .lineLimit(1).fixedSize(horizontal: true, vertical: false)
                } else if sub.nodeCount > 0 {
                    Text("\(sub.nodeCount) 节点")
                        .font(.system(size: 9 * k))
                        .foregroundColor(theme.tertiary)
                        .lineLimit(1).fixedSize(horizontal: true, vertical: false)
                }
            }
            .frame(height: 12 * k)
            if sub.ok && gaugeMode {
                HStack(alignment: .center, spacing: 4) {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(alignment: .firstTextBaseline, spacing: 2) {
                            Text(remainingNumber)
                                .font(.system(size: 22 * k, weight: .bold))
                                .foregroundColor(theme.primary)
                                .lineLimit(1).minimumScaleFactor(0.5).layoutPriority(1)
                            Text(remainingUnit)
                                .font(.system(size: 10 * k, weight: .semibold))
                                .foregroundColor(theme.primary.opacity(0.75)).lineLimit(1)
                        }
                        Text("已用 \(formatBytes(sub.used)) / \(sub.total > 0 ? formatBytes(sub.total) : "不限量")")
                            .font(.system(size: 9.5 * k)).foregroundColor(theme.tertiary)
                            .lineLimit(1).minimumScaleFactor(0.55)
                    }
                    .layoutPriority(1)
                    Spacer(minLength: 0)
                    gauge
                }
                .frame(height: 42 * k)
            } else if sub.ok {
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(remainingNumber)
                        .font(.system(size: 19 * k, weight: .bold))
                        .foregroundColor(theme.primary)
                        .lineLimit(1).minimumScaleFactor(0.55)
                    Text(remainingUnit)
                        .font(.system(size: 10 * k, weight: .semibold))
                        .foregroundColor(theme.primary.opacity(0.75))
                    Spacer(minLength: 0)
                    Text(sub.total > 0 ? "\(Int((sub.remainRatio * 100).rounded()))%" : "")
                        .font(.system(size: 11.5 * k, weight: .bold))
                        .foregroundColor(color)
                        .lineLimit(1).fixedSize(horizontal: true, vertical: false)
                }
                .frame(height: 19 * k)
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(theme.track)
                        Capsule().fill(color)
                            .frame(width: geo.size.width * CGFloat(sub.remainRatio))
                    }
                }
                .frame(height: max(3, 3.5 * k))
                HStack(alignment: .bottom, spacing: 4) {
                    bars
                    Text("今日 \(sub.todayUsed >= 0 ? formatBytes(sub.todayUsed) : "--")")
                        .font(.system(size: 9.5 * k))
                        .foregroundColor(theme.primary.opacity(0.85))
                        .lineLimit(1).minimumScaleFactor(0.55)
                        .layoutPriority(1)
                }
                .frame(height: 13 * k, alignment: .bottom)
                if wide {
                    // 1 个宽卡：已用一行，预计与到期横向铺开利用宽度
                    Text("已用 \(formatBytes(sub.used)) / \(sub.total > 0 ? formatBytes(sub.total) : "不限量")")
                        .font(.system(size: 10 * k))
                        .foregroundColor(theme.tertiary)
                        .lineLimit(1).minimumScaleFactor(0.65)
                        .frame(height: 11 * k, alignment: .leading)
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(forecastText)
                            .font(.system(size: 10 * k, weight: .semibold))
                            .foregroundColor(forecastColor)
                            .lineLimit(1).minimumScaleFactor(0.6)
                        Spacer(minLength: 0)
                        Text(sub.stale ? "刷新失败（缓存）" : expireShort)
                            .font(.system(size: 10 * k))
                            .foregroundColor(sub.stale ? .orange : theme.tertiary)
                            .lineLimit(1).minimumScaleFactor(0.65)
                    }
                    .frame(height: 11 * k)
                } else {
                    if gaugeMode {
                        Text("日均可用 \(dailyBudgetText)")
                            .font(.system(size: 10 * k)).foregroundColor(theme.primary.opacity(0.75))
                            .lineLimit(1).minimumScaleFactor(0.6)
                            .frame(height: 11 * k, alignment: .leading)
                    }
                    Text(forecastText)
                        .font(.system(size: 10 * k, weight: .semibold))
                        .foregroundColor(forecastColor)
                        .lineLimit(1).minimumScaleFactor(0.6)
                        .frame(height: 11 * k, alignment: .leading)
                    Text(sub.stale ? "刷新失败（缓存）" : expireLine)
                        .font(.system(size: 10 * k))
                        .foregroundColor(sub.stale ? .orange : theme.tertiary)
                        .lineLimit(1).minimumScaleFactor(0.55)
                        .frame(height: 11 * k, alignment: .leading)
                }
                Spacer(minLength: 0)
            } else {
                Text("未获取到流量")
                    .font(.system(size: 11 * k))
                    .foregroundColor(.orange)
                    .lineLimit(2)
                Spacer(minLength: 0)
            }
        }
        .padding(6 * k)
        .frame(width: cardWidth ?? side, height: side, alignment: .topLeading)
        .background(theme.cardBG)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // 7 天用量柱状图，与 App 同款：今日柱最亮、缺失日淡色小柱
    var bars: some View {
        let values = sub.history.count == 7 ? sub.history : [Int64](repeating: -1, count: 7)
        let maxValue = max(1, values.max() ?? 1)
        return HStack(alignment: .bottom, spacing: 1.5 * k) {
            ForEach(Array(values.enumerated()), id: \.offset) { index, value in
                RoundedRectangle(cornerRadius: 2)
                    .fill(color.opacity(value < 0 ? 0.15 : (index == 6 ? 1 : 0.55)))
                    .frame(width: max(3, 4.5 * k),
                           height: value <= 0 ? 3 : max(4, 13 * k * CGFloat(value) / CGFloat(maxValue)))
            }
        }
        .frame(height: 13 * k, alignment: .bottomLeading)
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

    var expireSeconds: Double? {
        guard sub.expire > 0 else { return nil }
        return Double(sub.expire) - Date().timeIntervalSince1970
    }
    var expireDays: Int? {
        guard let seconds = expireSeconds else { return nil }
        return Int(seconds / 86400)
    }
    // 与 App 紧凑卡同一口径：到期 X 小时 / 到期 X 天 / 长期
    var expireShort: String {
        guard let seconds = expireSeconds else { return "长期" }
        if seconds <= 0 { return "已到期" }
        if seconds < 86400 { return "到期 \(max(1, Int(ceil(seconds / 3600)))) 小时" }
        return "到期 \(Int(seconds / 86400)) 天"
    }

    var resetDays: Int? {
        guard sub.resetDay >= 1, sub.resetDay <= 31 else { return nil }
        let cal = Calendar.current
        let now = Date()
        let comps = cal.dateComponents([.year, .month, .day], from: now)
        func target(year: Int, month: Int) -> Date? {
            let first = cal.date(from: DateComponents(year: year, month: month, day: 1))
            guard let first = first,
                  let days = cal.range(of: .day, in: .month, for: first)?.count else { return nil }
            return cal.date(from: DateComponents(year: year, month: month,
                                                 day: min(sub.resetDay, days)))
        }
        var date = target(year: comps.year ?? 0, month: comps.month ?? 1)
        if let d = date, (comps.day ?? 1) > cal.component(.day, from: d) {
            let nextMonth = (comps.month ?? 1) == 12 ? 1 : (comps.month ?? 1) + 1
            let nextYear = (comps.month ?? 1) == 12 ? (comps.year ?? 0) + 1 : (comps.year ?? 0)
            date = target(year: nextYear, month: nextMonth)
        }
        guard let date = date else { return nil }
        let today = cal.startOfDay(for: now)
        return max(0, cal.dateComponents([.day], from: today, to: date).day ?? 0)
    }

    var expireLine: String {
        if !gaugeMode { return expireShort }
        var parts: [String] = [expireShort == "长期" ? "长期有效" : expireShort]
        if let r = resetDays { parts.append(r == 0 ? "今日重置" : "\(r) 天后重置") }
        else if gaugeMode { parts.append("不重置") }
        return parts.joined(separator: " · ")
    }

    // 预计够用，与 App 同一算法
    var forecast: (String, Color) {
        if sub.total <= 0 { return ("不限量", .green) }
        let past = sub.history.dropLast().filter { $0 > 0 }
        let values = !past.isEmpty ? Array(past) : (sub.todayUsed > 0 ? [sub.todayUsed] : [])
        if values.isEmpty { return ("用量统计中…", theme.tertiary) }
        let avg = Double(values.reduce(0, +)) / Double(values.count)
        let days = Int(Double(sub.remaining) / avg)
        let limits = [resetDays, expireDays].compactMap { $0 }
        if days > 999 { return ("按近期速度 充足", .green) }
        if let limit = limits.min() {
            if days >= limit { return ("预计够用 \(days) 天 ✓", .green) }
            return ("约 \(days) 天用完 · 早于重置", .orange)
        }
        return ("预计还能用 \(days) 天", days <= 7 ? .orange : .green)
    }
    var forecastText: String { forecast.0 }
    var forecastColor: Color { forecast.1 }

    // 右上状态，与 App 同一规则
    var statusText: String {
        if sub.stale { return "缓存" }
        if !sub.ok { return "失败" }
        if let seconds = expireSeconds, seconds <= 0 { return "已到期" }
        if sub.total > 0 && sub.remainRatio <= 0.2 { return "偏低" }
        if let e = expireDays, e <= 7 { return "偏低" }
        return "正常"
    }
    var statusColor: Color {
        statusText == "已到期" || statusText == "失败" ? .red : .orange
    }
}

struct SubWidgetView: View {
    var entry: SubEntry
    @Environment(\.colorScheme) private var colorScheme
    var theme: SubTheme { SubTheme(colorScheme) }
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
                    Text(subs.count == 1 && !subs[0].name.isEmpty ? subs[0].name : "订阅流量")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(theme.primary)
                    Spacer()
                    if let latest = subs.map({ $0.updatedAt }).max() {
                        HStack(spacing: 4) {
                            Text("更新 \(timeText(latest))")
                                .font(.system(size: 10))
                                .foregroundColor(theme.secondary)
                        }
                    }
                }
                .frame(height: 18)
                if subs.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("还没有填写订阅，打开 App 在设置里填写订阅链接。")
                            .font(.system(size: 12))
                            .foregroundColor(theme.primary.opacity(0.85))
                        if !entry.diagnostics.isEmpty {
                            Text(entry.diagnostics)
                                .font(.system(size: 10))
                                .foregroundColor(theme.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                } else {
                    HStack(alignment: .top, spacing: spacing) {
                        ForEach(Array(subs.enumerated()), id: \.offset) { i, sub in
                            // 卡宽按列宽填满：1 个整行、2 个两列铺满，不靠左留空白
                            SubWidgetCard(sub: sub, color: subColor(i), side: side,
                                          cardWidth: colW, wide: subs.count == 1, gaugeMode: subs.count == 2)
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
            LinearGradient(colors: theme.gradient,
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
