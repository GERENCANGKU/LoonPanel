import SwiftUI
import UIKit
import WidgetKit

struct ContentView: View {
    @State private var data: PanelData? = Store.load()
    @State private var subConfigs: [SubConfig] = Store.loadSubConfigs()
    @State private var subs: [SubInfo] = Store.loadSubConfigs()
        .compactMap { Store.loadSubInfo(url: $0.url.trimmingCharacters(in: .whitespacesAndNewlines)) }
    @State private var loading = false
    @State private var subsLoading = false
    @State private var showSettings = false
    @AppStorage("maskIP", store: Store.defaults) private var maskIP = true
    @AppStorage("mediumAutoMin", store: Store.defaults) private var mediumAutoMin = 10
    @AppStorage("largeAutoMin", store: Store.defaults) private var largeAutoMin = 10
    @AppStorage("subAutoMin", store: Store.defaults) private var subAutoMin = 60
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var colorScheme
    var theme: SubTheme { SubTheme(colorScheme) }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                topBar
                ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if let data = data {
                        // 第一卡（中号式）：中号头 + 双栈 + 风险检测八家，同一卡内
                        VStack(alignment: .leading, spacing: 7) {
                            UnifiedIPHeaderView(data: data, mask: maskIP, source: .medium)
                            ipBadges(data)
                            riskContent(data)
                        }
                        .padding(12)
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                        .longPressRefresh { Task { await refreshMedium() } }
                        // 第二卡（大号式）：大号头（评分条 + 风险行）+ 左 AI 单列、右流媒体双列
                        VStack(alignment: .leading, spacing: 8) {
                            LargeHeaderView(data: data, mask: maskIP)
                            serviceColumns(data)
                        }
                        .padding(14)
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                        .longPressRefresh { Task { await refreshLarge() } }
                    } else {
                        Text(loading ? "检测中…" : "暂无数据，下拉刷新")
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 60)
                    }
                    subSection
                }
                .padding(.horizontal, 16)
                .padding(.top, 24)
                .padding(.bottom, 16)
                }
                .refreshable { await refresh() }
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showSettings, onDismiss: {
                Task { await refreshSubs() }
            }) {
                SettingsView(maskIP: $maskIP, subConfigs: $subConfigs)
            }
            .task {
                // 启动先把配置镜像+快照写给小组件（显示缓存也写），再刷新
                Store.syncSubWidgetSnapshotFromCache()
                WidgetCenter.shared.reloadAllTimelines()
                await refresh()
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    Store.syncSubWidgetSnapshotFromCache()
                    WidgetCenter.shared.reloadAllTimelines()
                } else {
                    WidgetCenter.shared.reloadAllTimelines()
                }
            }
            .task(id: mediumAutoMin) { await autoRefresh(minutes: mediumAutoMin) { await refreshMedium() } }
            .task(id: largeAutoMin) { await autoRefresh(minutes: largeAutoMin) { await refreshLarge() } }
            .task(id: subAutoMin) { await autoRefresh(minutes: subAutoMin) { await refreshSubs() } }
        }
    }

    var titleRisks: [RiskItem] {
        guard let risks = data?.risks, !risks.isEmpty else {
            return RiskItem.placeholders
        }
        return risks
    }

    var titleExtraRisks: [RiskItem] {
        guard let extra = data?.extraRisks, !extra.isEmpty else {
            return RiskItem.extraPlaceholders
        }
        return extra
    }

    var topBar: some View {
        HStack(alignment: .center, spacing: 16) {
            NavigationLink {
                RiskSitesView(risks: titleRisks, extraRisks: titleExtraRisks)
            } label: {
                Text("LoonPanel")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .frame(height: 36)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Spacer()
            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 20))
                    .foregroundColor(.primary)
                    .frame(width: 36, height: 36)
                    .contentShape(Rectangle())
            }
            Button {
                Task { await refresh() }
            } label: {
                Group {
                    if loading { ProgressView().tint(.primary) } else { Image(systemName: "arrow.clockwise") }
                }
                .font(.system(size: 20))
                .foregroundColor(.primary)
                .frame(width: 36, height: 36)
                .contentShape(Rectangle())
            }
            .disabled(loading)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
    }

    func ipBadges(_ data: PanelData) -> some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 5) {
                IPBadge(ip: data.localV4, v6: false, mask: maskIP)
                IPBadge(ip: data.localV6, v6: true, mask: maskIP)
            }
            .frame(maxWidth: .infinity)
            VStack(spacing: 5) {
                IPBadge(ip: data.nodeV4, v6: false, mask: maskIP)
                IPBadge(ip: data.nodeV6, v6: true, mask: maskIP)
            }
            .frame(maxWidth: .infinity)
        }
    }

    func riskContent(_ data: PanelData) -> some View {
        let risks = data.risks.isEmpty ? RiskItem.placeholders : data.risks
        let worst = risks.filter { $0.level < 4 }.max { $0.level < $1.level }
        return VStack(alignment: .leading, spacing: 6) {
            NavigationLink {
                RiskSitesView(risks: risks,
                              extraRisks: data.extraRisks.isEmpty
                                  ? RiskItem.extraPlaceholders : data.extraRisks)
            } label: {
                HStack(spacing: 6) {
                    Text("风险检测")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.secondary)
                    Spacer()
                    if let worst = worst {
                        Pill(text: "最严重 \(worst.name) \(worst.text)", color: worst.color, fontSize: PillMetrics.fontSize)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            HStack(alignment: .top, spacing: 12) {
                VStack(spacing: 2) {
                    ForEach(Array(risks.prefix(4))) { RiskRow(item: $0) }
                }
                .frame(maxWidth: .infinity)
                VStack(spacing: 2) {
                    ForEach(Array(risks.dropFirst(4))) { RiskRow(item: $0) }
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    // 大号卡下方左右两栏：左 AI 单列、右流媒体双列，宽度约 36% / 64%
    func serviceColumns(_ data: PanelData) -> some View {
        // 照原大号：左右 flex 1:2，内面板 padding [6,8]、标题高 18、标题与内容 gap 8；
        // AI 9 行行距 7，流媒体 6 行行距拉开到与 AI 等高
        let aiContent = CGFloat(max(1, data.ai.count)) * PillMetrics.height + CGFloat(max(0, data.ai.count - 1)) * 7
        // AI pill 单独缩小，行距拉开保持与流媒体面板等高、末行对齐
        let aiSpacing: CGFloat = data.ai.count > 1
            ? (aiContent - CGFloat(data.ai.count) * PillMetrics.aiHeight) / CGFloat(data.ai.count - 1)
            : 7
        let streamRows = max(1, (data.stream.count + 1) / 2)
        let streamSpacing = streamRows > 1
            ? max(7, (aiContent - CGFloat(streamRows) * PillMetrics.height) / CGFloat(streamRows - 1))
            : 7
        let height = 12 + 18 + 8 + aiContent
        return GeometryReader { geo in
            HStack(alignment: .top, spacing: 10) {
                servicePanel(title: "AI 检测", count: "\(data.aiOk)/\(data.ai.count) 可用",
                             items: data.ai, columns: 1, rowSpacing: aiSpacing, isAI: true)
                    .frame(width: (geo.size.width - 10) / 3)
                servicePanel(title: "流媒体", count: "\(data.streamOk)/\(data.stream.count) 可看",
                             items: data.stream, columns: 2, rowSpacing: streamSpacing)
                    .frame(width: (geo.size.width - 10) * 2 / 3)
            }
        }
        .frame(height: height)
    }

    func servicePanel(title: String, count: String, items: [ServiceItem], columns: Int, rowSpacing: CGFloat, isAI: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 4) {
                Text(title).font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer()
                Text(count).font(.system(size: 10)).foregroundColor(.secondary)
                    .lineLimit(1)
            }
            ServiceGrid(items: items, columns: columns, spacing: 10, rowSpacing: rowSpacing,
                        pillWidth: isAI ? PillMetrics.aiWidth : PillMetrics.width,
                        pillHeight: isAI ? PillMetrics.aiHeight : PillMetrics.height,
                        fontSize: isAI ? PillMetrics.aiFontSize : PillMetrics.fontSize,
                        iconSize: isAI ? PillMetrics.aiIconSize : 16)
            Spacer(minLength: 0)
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color(.tertiarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    var subSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: "chart.pie.fill")
                    .foregroundColor(Color(red: 0.75, green: 0.35, blue: 0.95))
                Text(subs.count == 1 && !subs[0].name.isEmpty ? subs[0].name : "订阅流量").font(.system(size: 13, weight: .semibold))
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
            if subs.isEmpty {
                HStack(spacing: 8) {
                    if hasSubConfigs || subsLoading { ProgressView().tint(theme.primary) }
                    Text(hasSubConfigs || subsLoading
                         ? "订阅已填写，正在获取流量…"
                         : "还没有填写订阅，点右上角设置填写订阅链接后显示流量。")
                        .font(.system(size: 13))
                        .foregroundColor(theme.primary.opacity(0.85))
                }
                .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                .padding(.vertical, 8)
            } else if subs.count == 3 {
                // 3 个订阅：三列卡片
                HStack(alignment: .top, spacing: 6) {
                    ForEach(Array(subs.enumerated()), id: \.offset) { i, sub in
                        SubCardView(sub: sub, color: subColor(i), compact: true)
                            .frame(maxWidth: .infinity)
                            .frame(height: 104)
                    }
                }
            } else if subs.count == 4 {
                // 4 个订阅：左同心圆环 + 右列表
                subFourLayout.frame(height: 104)
            } else if subs.count == 2 {
                // 2 个订阅：两列正方形卡，等宽等高（与 3 个正方形风格一致）
                HStack(alignment: .top, spacing: 6) {
                    ForEach(Array(subs.enumerated()), id: \.offset) { i, sub in
                        SubCardView(sub: sub, color: subColor(i), square: true)
                            .frame(maxWidth: .infinity)
                            .frame(height: 104)
                    }
                }
            } else if subs.count == 1 {
                // 1 个订阅：单卡填满整行宽度，横向排布，不留半边空白
                SubCardView(sub: subs[0], color: subColor(0), wide: true)
                    .frame(maxWidth: .infinity)
                    .frame(height: 104)
            } else {
                // 兜底两列；不用 LazyVGrid（滚动区里偶发高度塌陷）
                VStack(spacing: 10) {
                    ForEach(Array(stride(from: 0, to: subs.count, by: 2)), id: \.self) { row in
                        HStack(alignment: .top, spacing: 10) {
                            SubCardView(sub: subs[row], color: subColor(row))
                            if row + 1 < subs.count {
                                SubCardView(sub: subs[row + 1], color: subColor(row + 1))
                            } else {
                                Color.clear.frame(maxWidth: .infinity, minHeight: 84)
                            }
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .padding(8)
        .background(
            LinearGradient(colors: theme.gradient,
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .longPressRefresh { Task { await refreshSubs() } }
    }

    var subFourLayout: some View {
        HStack(alignment: .center, spacing: 10) {
            ZStack {
                ForEach(Array(subs.enumerated()), id: \.offset) { i, sub in
                    let diameter = CGFloat(64 - i * 15)
                    Circle()
                        .stroke(subColor(i).opacity(0.22), lineWidth: 5)
                        .frame(width: diameter, height: diameter)
                    Circle()
                        .trim(from: 0, to: sub.ok ? max(0.001, sub.remainRatio) : 0.001)
                        .stroke(subColor(i), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .frame(width: diameter, height: diameter)
                }
            }
            .frame(width: 70, height: 70)
            VStack(alignment: .leading, spacing: 3) {
                ForEach(Array(subs.enumerated()), id: \.offset) { i, sub in
                    if i > 0 { Spacer(minLength: 1) }
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 5) {
                            Circle().fill(subColor(i)).frame(width: 7, height: 7)
                            Text(sub.name.isEmpty ? "订阅" : sub.name)
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundColor(theme.primary)
                                .lineLimit(1).minimumScaleFactor(0.6)
                            Spacer()
                            if sub.loading && !sub.ok {
                                Text("获取中…").font(.system(size: 11))
                                    .foregroundColor(theme.secondary)
                            } else if sub.ok {
                                Text(sub.total > 0 ? formatBytes(sub.remaining) : "不限量")
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .foregroundColor(theme.primary)
                                    .lineLimit(1)
                                Text(sub.total > 0 ? "\(Int((sub.remainRatio * 100).rounded()))%" : "")
                                    .font(.system(size: 10.5, weight: .bold))
                                    .foregroundColor(subColor(i))
                                    .frame(width: 38, alignment: .trailing)
                            } else {
                                Text("失败").font(.system(size: 11, weight: .semibold))
                                    .foregroundColor(.orange)
                            }
                        }
                        HStack(spacing: 6) {
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(theme.track)
                                    Capsule().fill(subColor(i))
                                        .frame(width: geo.size.width * CGFloat(sub.ok ? sub.remainRatio : 0))
                                }
                            }
                            .frame(height: 3)
                            if sub.ok {
                                Text(sub.expireDisplayText)
                                    .font(.system(size: 9))
                                    .foregroundColor(theme.tertiary)
                                    .lineLimit(1).minimumScaleFactor(0.6)
                                    .fixedSize(horizontal: true, vertical: false)
                            }
                        }
                        if !sub.ok && !sub.loading, let error = sub.error, !error.isEmpty {
                            Text(error).font(.system(size: 10)).foregroundColor(.orange)
                                .lineLimit(1)
                        }
                    }
                }
            }
            .padding(6)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .background(theme.cardBG)
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }

    var hasSubConfigs: Bool {
        let stored = Store.loadSubConfigs()
        let source = stored.isEmpty ? subConfigs : stored
        return source.contains {
            !$0.url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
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

    func autoRefresh(minutes: Int, action: @escaping () async -> Void) async {
        guard minutes > 0 else { return }
        while !Task.isCancelled {
            try? await Task.sleep(nanoseconds: UInt64(minutes) * 60 * 1_000_000_000)
            if Task.isCancelled { return }
            if scenePhase == .active { await action() }
        }
    }

    func haptic() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    func refreshMedium() async {
        guard let current = data, !loading else { return }
        loading = true
        data = await Fetcher.fetchMedium(previous: current)
        if let data { Notifier.updateRiskBadge(risks: data.risks) }
        WidgetCenter.shared.reloadAllTimelines()
        loading = false
    }

    func refreshLarge() async {
        guard let current = data, !loading else { return }
        loading = true
        data = await Fetcher.fetchLarge(previous: current)
        WidgetCenter.shared.reloadAllTimelines()
        loading = false
    }

    func refresh() async {
        guard !loading else { return }
        loading = true
        subConfigs = Store.loadSubConfigs()
        // 订阅独立更新，不等整页检测完，免得卡片长时间空白
        Task { await refreshSubs() }
        let result = await Fetcher.fetchAll(previous: data) { partial in
            data = partial
            Notifier.updateRiskBadge(risks: partial.risks)
        }
        data = result
        Notifier.updateRiskBadge(risks: result.risks)
        WidgetCenter.shared.reloadAllTimelines()
        loading = false
    }

    func refreshSubs() async {
        subConfigs = Store.loadSubConfigs()
        Store.syncSubWidgetSnapshotFromCache()
        WidgetCenter.shared.reloadAllTimelines()
        let configs = activeSubConfigs
        if configs.isEmpty {
            subs = []
            subsLoading = false
            return
        }
        // 先放占位卡显示「正在获取」，有缓存先显示缓存，绝不空白
        if subs.count != configs.count {
            subs = configs.map { config in
                if let cached = Store.loadSubInfo(
                    url: config.url.trimmingCharacters(in: .whitespacesAndNewlines)),
                   cached.ok {
                    return cached
                }
                var placeholder = SubInfo(name: subDisplayName(config))
                placeholder.loading = true
                return placeholder
            }
        }
        subsLoading = true
        subs = await fetchSubs()
        subsLoading = false
        // 写小组件快照并主动刷新时间线，小组件不再靠自己读配置/并行抓取才有数据
        Store.saveSubWidgetSnapshot(subs)
        WidgetCenter.shared.reloadAllTimelines()
        Notifier.requestPermissionIfNeeded()
        Notifier.check(subs: subs)
    }

    var activeSubConfigs: [SubConfig] {
        let stored = Store.loadSubConfigs()
        let source = stored.contains {
            !$0.url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        } ? stored : subConfigs
        return source.filter {
            !$0.url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }

    func subDisplayName(_ config: SubConfig) -> String {
        let name = config.name.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? "订阅" : name
    }

    func fetchSubs() async -> [SubInfo] {
        // 以保存的配置为准，避免设置里刚填的链接没同步到页面状态
        let stored = Store.loadSubConfigs()
        let source = stored.contains {
            !$0.url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        } ? stored : subConfigs
        let configs = source.filter {
            !$0.url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        if configs.isEmpty { return [] }
        // 整体 20 秒上限，超时也给每张卡明确失败原因，不无限转圈/空白
        return await withTaskGroup(of: [SubInfo]?.self) { group in
            group.addTask {
                await withTaskGroup(of: (Int, SubInfo).self) { inner in
                    for (i, config) in configs.enumerated() {
                        inner.addTask { (i, await Fetcher.subInfo(config: config)) }
                    }
                    var out = [SubInfo?](repeating: nil, count: configs.count)
                    for await (i, item) in inner { out[i] = item }
                    return out.enumerated().map { i, item in
                        item ?? {
                            var failed = SubInfo(name: self.subDisplayName(configs[i]))
                            failed.error = "未获取到流量，检查链接后下拉刷新"
                            return failed
                        }()
                    }
                }
            }
            group.addTask {
                try? await Task.sleep(nanoseconds: 20_000_000_000)
                return nil
            }
            for await result in group {
                if let result = result {
                    group.cancelAll()
                    return result
                }
                group.cancelAll()
                return configs.map { config in
                    if let cached = Store.loadSubInfo(
                        url: config.url.trimmingCharacters(in: .whitespacesAndNewlines)),
                       cached.ok {
                        var stale = cached
                        stale.stale = true
                        stale.error = "请求超时（20 秒），换个节点再刷新"
                        return stale
                    }
                    var failed = SubInfo(name: self.subDisplayName(config))
                    failed.error = "请求超时（20 秒），当前节点到机场不通，换个节点或检查链接再刷新"
                    return failed
                }
            }
            return []
        }
    }
}

struct SubCardView: View {
    var sub: SubInfo
    var color: Color
    var compact: Bool = false
    var square: Bool = false
    var wide: Bool = false
    @Environment(\.colorScheme) private var colorScheme
    var theme: SubTheme { SubTheme(colorScheme) }

    var body: some View {
        if wide && sub.ok {
            singleLayout
        } else {
            cardBody
        }
    }

    // 1 订阅参考排版：左大圆环+剩%，右白色卡剩余/已用/总量/日均
    var singleLayout: some View {
        // 在缩小二分之一版基础上放大 50%（约原 3/4 高）
        HStack(alignment: .center, spacing: 7) {
            // 圆环本身与右白卡垂直居中；「剩%」悬浮在圆环下方，不参与居中计算
            ZStack {
                Circle().stroke(color.opacity(0.22), lineWidth: 5)
                Circle()
                    .trim(from: 0, to: max(0.001, sub.remainRatio))
                    .stroke(color, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            .frame(width: 40, height: 40)
            .padding(3) // 描边不贴边裁切
            .overlay(alignment: .bottom) {
                Text("剩 \(Int((sub.remainRatio * 100).rounded()))%")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(color)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .offset(y: 13)
            }
            .frame(width: 50)
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text(remainingNumber)
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(theme.primary)
                            .lineLimit(1).minimumScaleFactor(0.5).layoutPriority(1)
                        Text(remainingUnit)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(theme.secondary)
                            .lineLimit(1).fixedSize(horizontal: true, vertical: false)
                    }
                    Text("已用 \(formatBytes(sub.used)) · 总量 \(sub.total > 0 ? formatBytes(sub.total) : "不限量") · 日均 \(dailyBudgetText)")
                        .font(.system(size: 9.5))
                        .foregroundColor(theme.secondary)
                        .lineLimit(1).minimumScaleFactor(0.55)
                }
                Text("\(forecastText) · \(singleBottomLine)")
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundColor(sub.stale ? .orange : forecastColor)
                    .lineLimit(1).minimumScaleFactor(0.55)
            }
            .padding(6)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .background(theme.cardBG)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .padding(.bottom, 10) // 给圆环下方悬浮的「剩%」留位，不裁切
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    func singleStat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label).font(.system(size: 8)).foregroundColor(theme.secondary).lineLimit(1)
            Text(value).font(.system(size: 9, weight: .semibold))
                .foregroundColor(theme.primary).lineLimit(1).minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    var singleBottomLine: String {
        var parts: [String] = [sub.expireDisplayText]
        if let r = resetDays { parts.append(r == 0 ? "今日重置" : "\(r) 天后重置") }
        if sub.nodeCount > 0 { parts.append("\(sub.nodeCount) 节点") }
        parts.append("今日 \(sub.todayUsed >= 0 ? formatBytes(sub.todayUsed) : "--")")
        if sub.stale { parts.append("缓存") }
        return parts.joined(separator: " · ")
    }

    // 2 订阅半圆仪表：放大一档并靠右贴卡边；圆内缩半个线宽+1 防顶部削平，整体右移吃掉弧右内缩空白
    var gauge: some View {
        VStack(spacing: 0) {
            ZStack {
                Circle().trim(from: 0.5, to: 1.0)
                    .stroke(color.opacity(0.22), style: StrokeStyle(lineWidth: 8, lineCap: .round))
                Circle().trim(from: 0.5, to: 0.5 + 0.5 * max(0.001, sub.remainRatio))
                    .stroke(color, style: StrokeStyle(lineWidth: 8, lineCap: .round))
            }
            .padding(5)
            .frame(width: 50, height: 50)
            .frame(height: 28, alignment: .top)
            .clipped()
            Text("\(Int((sub.remainRatio * 100).rounded()))%")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(color)
                .lineLimit(1)
                .frame(width: 50, alignment: .center)
        }
        .frame(width: 50, alignment: .trailing)
        // 右移 4.5：弧外缘贴近卡右边缘（卡内边距 6），不再留弧右空白；百分比随之右移仍居中于弧下
        .offset(x: 4.5)
    }

    var cardBody: some View {
        VStack(alignment: .leading, spacing: compact ? 2 : (square ? 1 : 4)) {
            HStack(spacing: 5) {
                Circle().fill(color).frame(width: 7, height: 7)
                Text(sub.name.isEmpty ? "订阅" : sub.name)
                    .font(.system(size: compact ? 10.5 : 11, weight: .semibold))
                    .foregroundColor(theme.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: 2)
                if statusText != "正常" {
                    Text(statusText)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(statusColor)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                } else if sub.nodeCount > 0 {
                    Text("\(sub.nodeCount) 节点")
                        .font(.system(size: 11))
                        .foregroundColor(theme.tertiary)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                }
            }
            .frame(height: (compact || square) ? 12 : nil)
            if sub.loading && !sub.ok {
                HStack(spacing: 8) {
                    ProgressView().tint(theme.primary)
                    Text("正在获取流量…")
                        .font(.system(size: 12))
                        .foregroundColor(theme.primary.opacity(0.85))
                }
                .padding(.vertical, 16)
            } else if sub.ok && compact {
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text(remainingNumber)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(theme.primary)
                        .lineLimit(1).minimumScaleFactor(0.6)
                    Text(remainingUnit)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(theme.primary.opacity(0.75))
                    Spacer()
                    Text(sub.total > 0 ? "\(Int((sub.remainRatio * 100).rounded()))%" : "")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(color)
                        .lineLimit(1).fixedSize(horizontal: true, vertical: false)
                }
                .frame(height: 17)
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(theme.track)
                        Capsule().fill(color)
                            .frame(width: geo.size.width * CGFloat(sub.remainRatio))
                    }
                }
                .frame(height: 3)
                // 剩余高度均匀分到各行之间；柱状图与进度条至少拉开 4，不顶线、底部不留大空白
                Spacer(minLength: 4)
                HStack(alignment: .bottom, spacing: 3) {
                    bars
                    Text("今日 \(sub.todayUsed >= 0 ? formatBytes(sub.todayUsed) : "--")")
                        .font(.system(size: 10))
                        .foregroundColor(theme.primary.opacity(0.85))
                        .lineLimit(1).minimumScaleFactor(0.55)
                        .layoutPriority(1)
                }
                .frame(height: 14, alignment: .bottom)
                Spacer(minLength: 2)
                Text(forecastText)
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundColor(forecastColor)
                    .lineLimit(1).minimumScaleFactor(0.65)
                    .frame(height: 11, alignment: .leading)
                Spacer(minLength: 2)
                Text(sub.stale ? "刷新失败（缓存）" : expireShort)
                    .font(.system(size: 9.5))
                    .foregroundColor(sub.stale ? .orange : theme.tertiary)
                    .lineLimit(1).minimumScaleFactor(0.55)
                    .frame(height: 11, alignment: .leading)
            } else if sub.ok && square {
                // 2 订阅方卡：内容压缩进正方形，数字单行自动缩字不换行
                HStack(alignment: .center, spacing: 6) {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(alignment: .firstTextBaseline, spacing: 3) {
                            Text(remainingNumber)
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(theme.primary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.5)
                                .layoutPriority(1)
                            Text(remainingUnit)
                                .font(.system(size: 9.5, weight: .semibold))
                                .foregroundColor(theme.primary.opacity(0.75))
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                        }
                        Text("已用 \(formatBytes(sub.used)) / \(sub.total > 0 ? formatBytes(sub.total) : "不限量")")
                            .font(.system(size: 10))
                            .foregroundColor(theme.tertiary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                    }
                    .layoutPriority(1)
                    Spacer(minLength: 0)
                    gauge
                }
                .frame(height: 42)
                Spacer(minLength: 0)
                HStack(alignment: .bottom, spacing: 6) {
                    bars
                    Text("今日 \(sub.todayUsed >= 0 ? formatBytes(sub.todayUsed) : "--")")
                        .font(.system(size: 9.5))
                        .foregroundColor(theme.primary.opacity(0.85))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .layoutPriority(1)
                }
                .frame(height: 11, alignment: .bottom)
                // 剩余高度均匀分到各行之间，不堆成中间空白
                Spacer(minLength: 0)
                Text(forecastText)
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundColor(forecastColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(height: 10, alignment: .leading)
                Spacer(minLength: 0)
                Text(sub.stale ? "\(expireLine) · 缓存" : expireLine)
                    .font(.system(size: 9.5))
                    .foregroundColor(sub.stale ? .orange : theme.tertiary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(height: 10, alignment: .leading)
                Spacer(minLength: 0)
            } else if sub.ok && wide {
                // 1 订阅宽卡：左剩余/柱状图、右大圆环，底部三项横向铺满
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text(remainingNumber)
                                .font(.system(size: 34, weight: .bold))
                                .foregroundColor(theme.primary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.5)
                                .layoutPriority(1)
                            Text(remainingUnit)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(theme.primary.opacity(0.75))
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                        }
                        Text("已用 \(formatBytes(sub.used)) / \(sub.total > 0 ? formatBytes(sub.total) : "不限量")")
                            .font(.system(size: 11))
                            .foregroundColor(theme.tertiary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        HStack(alignment: .bottom, spacing: 8) {
                            bars
                            Text("今日 \(sub.todayUsed >= 0 ? formatBytes(sub.todayUsed) : "--")")
                                .font(.system(size: 12))
                                .foregroundColor(theme.primary.opacity(0.85))
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                        }
                        .frame(height: 16, alignment: .bottom)
                    }
                    .layoutPriority(1)
                    Spacer(minLength: 0)
                    ring
                }
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text("日均可用 \(dailyBudgetText)")
                        .font(.system(size: 12))
                        .foregroundColor(theme.primary.opacity(0.75))
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                    Spacer(minLength: 0)
                    Text(forecastText)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(forecastColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                    Spacer(minLength: 0)
                    Text(sub.stale ? "\(expireLine) · 缓存" : expireLine)
                        .font(.system(size: 12))
                        .foregroundColor(sub.stale ? .orange : theme.tertiary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                }
                if sub.stale, let error = sub.error, !error.isEmpty {
                    Text("刷新失败：\(error)（显示缓存）")
                        .font(.system(size: 10))
                        .foregroundColor(.orange)
                        .lineLimit(2)
                }
            } else if sub.ok {
                HStack(alignment: .center, spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(alignment: .firstTextBaseline, spacing: 3) {
                            Text(remainingNumber)
                                .font(.system(size: 26, weight: .bold))
                                .foregroundColor(theme.primary)
                            Text(remainingUnit)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(theme.primary.opacity(0.75))
                        }
                        Text("已用 \(formatBytes(sub.used)) / \(sub.total > 0 ? formatBytes(sub.total) : "不限量")")
                            .font(.system(size: 10))
                            .foregroundColor(theme.tertiary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    Spacer()
                    ring
                }
                HStack(alignment: .bottom, spacing: 8) {
                    bars
                    Text("今日 \(sub.todayUsed >= 0 ? formatBytes(sub.todayUsed) : "--")")
                        .font(.system(size: 11))
                        .foregroundColor(theme.primary.opacity(0.85))
                        .lineLimit(1)
                }
                Text("日均可用 \(dailyBudgetText)")
                    .font(.system(size: 11))
                    .foregroundColor(theme.primary.opacity(0.75))
                Text(forecastText)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(forecastColor)
                Text(expireLine)
                    .font(.system(size: 11))
                    .foregroundColor(theme.tertiary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                if sub.stale, let error = sub.error, !error.isEmpty {
                    Text("刷新失败：\(error)（显示缓存）")
                        .font(.system(size: 10))
                        .foregroundColor(.orange)
                        .lineLimit(3)
                }
            } else {
                Text((sub.error?.isEmpty == false) ? sub.error! : "未获取到流量，检查链接后下拉刷新")
                    .font(.system(size: 12))
                    .foregroundColor(.orange)
                    .lineLimit(5)
                    .padding(.vertical, 12)
            }
        }
        .padding(compact ? 6 : (square ? 6 : (wide ? 8 : 8)))
        .frame(maxWidth: .infinity, maxHeight: .infinity,
               alignment: .topLeading)
        .background(theme.cardBG)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    var ring: some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.25), lineWidth: square ? 5 : (wide ? 8 : 6))
            Circle()
                .trim(from: 0, to: max(0.001, sub.remainRatio))
                .stroke(color, style: StrokeStyle(lineWidth: square ? 5 : (wide ? 8 : 6), lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text("\(Int((sub.remainRatio * 100).rounded()))%")
                .font(.system(size: wide ? 16 : 11, weight: .bold))
                .foregroundColor(color)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(width: square ? 42 : (wide ? 72 : 46), height: square ? 42 : (wide ? 72 : 46))
    }

    var bars: some View {
        let values = sub.history.count == 7 ? sub.history : [Int64](repeating: -1, count: 7)
        let maxValue = max(1, values.max() ?? 1)
        return HStack(alignment: .bottom, spacing: compact ? 2 : 3) {
            ForEach(Array(values.enumerated()), id: \.offset) { index, value in
                RoundedRectangle(cornerRadius: 2)
                    .fill(color.opacity(value < 0 ? 0.15 : (index == 6 ? 1 : 0.55)))
                    .frame(width: compact ? 5 : 7,
                           height: value <= 0 ? 3 : max(4, (compact ? 12 : 14) * CGFloat(value) / CGFloat(maxValue)))
            }
        }
        .frame(width: compact ? 47 : 67, height: compact ? 12 : 14, alignment: .bottomLeading)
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

    var expireText: String? {
        // 具体日期 + 倒计时 / 长期有效 / 到期 --，与小组件同一口径
        sub.expireDisplayText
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

    var dailyBudgetText: String {
        var candidates: [Int] = []
        if let r = resetDays { candidates.append(max(1, r)) }
        if let e = expireDays, e > 0 { candidates.append(e) }
        guard let days = candidates.min(), sub.total > 0 else { return "--" }
        return formatBytes(sub.remaining / Int64(days))
    }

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

    var expireLine: String {
        var parts: [String] = [sub.expireDisplayText]
        if let r = resetDays {
            parts.append(r == 0 ? "今日重置" : "\(r) 天后重置")
        } else {
            parts.append("不重置")
        }
        return parts.joined(separator: " · ")
    }

    var expireShort: String {
        sub.expireDisplayText
    }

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


// 长按卡片固定往上弹出刷新按钮（三个卡片一致，不用系统 contextMenu 上下乱弹）
struct LongPressRefreshModifier: ViewModifier {
    let action: () -> Void
    @State private var show = false
    @State private var hideTask: Task<Void, Never>?

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                if show {
                    Button {
                        hideTask?.cancel()
                        withAnimation(.easeOut(duration: 0.15)) { show = false }
                        action()
                    } label: {
                        Label("刷新", systemImage: "arrow.clockwise")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 22)
                            .frame(height: 36)
                            .background(Color(.darkGray))
                            .clipShape(Capsule())
                            .shadow(color: .black.opacity(0.35), radius: 8, y: 3)
                    }
                    .offset(y: -22)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .zIndex(show ? 10 : 0)
            .onLongPressGesture(minimumDuration: 0.45, maximumDistance: 20) {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                withAnimation(.easeOut(duration: 0.18)) { show = true }
                hideTask?.cancel()
                hideTask = Task {
                    try? await Task.sleep(nanoseconds: 3_000_000_000)
                    guard !Task.isCancelled else { return }
                    withAnimation(.easeOut(duration: 0.15)) { show = false }
                }
            }
    }
}

extension View {
    func longPressRefresh(action: @escaping () -> Void) -> some View {
        modifier(LongPressRefreshModifier(action: action))
    }
}
