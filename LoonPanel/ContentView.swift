import SwiftUI
import WidgetKit

struct ContentView: View {
    @State private var data: PanelData? = Store.load()
    @State private var subConfigs: [SubConfig] = Store.loadSubConfigs()
    @State private var subs: [SubInfo] = Store.loadSubConfigs()
        .compactMap { Store.loadSubInfo(url: $0.url.trimmingCharacters(in: .whitespacesAndNewlines)) }
    @State private var loading = false
    @State private var showSettings = false
    @AppStorage("maskIP", store: Store.defaults) private var maskIP = true

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                topBar
                ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if let data = data {
                        // 第一卡（中号式）：中号头 + 双栈 + 风险检测八家，同一卡内
                        VStack(alignment: .leading, spacing: 4) {
                            UnifiedIPHeaderView(data: data, mask: maskIP, source: .medium)
                            ipBadges(data)
                            Spacer().frame(height: 2)
                            riskContent(data)
                        }
                        .padding(12)
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                        // 第二卡（大号式）：大号头（评分条 + 风险行）+ 左 AI 单列、右流媒体双列
                        VStack(alignment: .leading, spacing: 8) {
                            LargeHeaderView(data: data, mask: maskIP)
                            serviceColumns(data)
                        }
                        .padding(14)
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                    } else {
                        Text(loading ? "检测中…" : "暂无数据，下拉刷新")
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 60)
                    }
                    subSection
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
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
            .task { await refresh() }
        }
    }

    var titleRisks: [RiskItem] {
        guard let risks = data?.risks, !risks.isEmpty else {
            return RiskItem.placeholders
        }
        return risks
    }

    var topBar: some View {
        HStack(alignment: .center, spacing: 16) {
            NavigationLink {
                RiskSitesView(risks: titleRisks)
            } label: {
                Text("LoonPanel")
                    .font(.system(size: 20, weight: .bold))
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
                    .frame(width: 36, height: 36)
                    .contentShape(Rectangle())
            }
            Button {
                Task { await refresh() }
            } label: {
                Group {
                    if loading { ProgressView() } else { Image(systemName: "arrow.clockwise") }
                }
                .font(.system(size: 20))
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
                RiskSitesView(risks: risks)
            } label: {
                HStack(spacing: 6) {
                    Text("风险检测")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.secondary)
                    Spacer()
                    if let worst = worst {
                        Pill(text: "最严重 \(worst.name) \(worst.text)", color: worst.color, fontSize: 10)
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
        let aiContent = CGFloat(max(1, data.ai.count)) * 20 + CGFloat(max(0, data.ai.count - 1)) * 7
        let height = 12 + 18 + 8 + aiContent
        return GeometryReader { geo in
            HStack(alignment: .top, spacing: 10) {
                servicePanel(title: "AI 检测", count: "\(data.aiOk)/\(data.ai.count) 可用",
                             items: data.ai, columns: 1, rowSpacing: 7)
                    .frame(width: (geo.size.width - 10) / 3)
                servicePanel(title: "流媒体", count: "\(data.streamOk)/\(data.stream.count) 可看",
                             items: data.stream, columns: 2, rowSpacing: 23)
                    .frame(width: (geo.size.width - 10) * 2 / 3)
            }
        }
        .frame(height: height)
    }

    func servicePanel(title: String, count: String, items: [ServiceItem], columns: Int, rowSpacing: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 4) {
                Text(title).font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer()
                Text(count).font(.system(size: 10)).foregroundColor(.secondary)
                    .lineLimit(1)
            }
            ServiceGrid(items: items, columns: columns, spacing: 10, rowSpacing: rowSpacing)
            Spacer(minLength: 0)
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color(.tertiarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    var subSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "chart.pie.fill")
                    .foregroundColor(Color(red: 0.75, green: 0.35, blue: 0.95))
                Text("订阅流量").font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
                Spacer()
                if let latest = subs.map({ $0.updatedAt }).max() {
                    HStack(spacing: 4) {
                        Circle().fill(Color.orange).frame(width: 6, height: 6)
                        Text("更新 \(timeText(latest))")
                            .font(.system(size: 11))
                            .foregroundColor(.white.opacity(0.65))
                    }
                }
            }
            if subs.isEmpty {
                Text(hasSubConfigs
                     ? "订阅已填写，正在获取流量…"
                     : "还没有填写订阅，点右上角设置填写订阅链接后显示流量。")
                    .font(.system(size: 13))
                    .foregroundColor(.white.opacity(0.7))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 8)
            } else {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10),
                                    GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(Array(subs.enumerated()), id: \.offset) { index, sub in
                        SubCardView(sub: sub, color: subColor(index))
                    }
                }
            }
        }
        .padding(12)
        .background(
            LinearGradient(colors: [Color(red: 0.10, green: 0.06, blue: 0.20),
                                    Color(red: 0.04, green: 0.08, blue: 0.19),
                                    Color(red: 0.02, green: 0.07, blue: 0.05)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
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

    func refresh() async {
        guard !loading else { return }
        loading = true
        subConfigs = Store.loadSubConfigs()
        let subsTask = Task { await fetchSubs() }
        let result = await Fetcher.fetchAll(previous: data) { partial in
            data = partial
        }
        data = result
        subs = await subsTask.value
        WidgetCenter.shared.reloadAllTimelines()
        loading = false
    }

    func refreshSubs() async {
        subConfigs = Store.loadSubConfigs()
        subs = await fetchSubs()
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
        return await withTaskGroup(of: (Int, SubInfo).self) { group in
            for (i, config) in configs.enumerated() {
                group.addTask { (i, await Fetcher.subInfo(config: config)) }
            }
            var out = [SubInfo?](repeating: nil, count: configs.count)
            for await (i, item) in group { out[i] = item }
            return out.compactMap { $0 }
        }
    }
}

struct SubCardView: View {
    var sub: SubInfo
    var color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 5) {
                Circle().fill(color).frame(width: 7, height: 7)
                Text(sub.name)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                Spacer()
                if sub.nodeCount > 0 {
                    Text("\(sub.nodeCount) 节点")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.6))
                } else if statusText != "正常" {
                    Text(statusText)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(statusColor)
                }
            }
            if sub.ok {
                HStack(alignment: .center, spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(alignment: .firstTextBaseline, spacing: 3) {
                            Text(remainingNumber)
                                .font(.system(size: 26, weight: .bold))
                                .foregroundColor(.white)
                            Text(remainingUnit)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.white.opacity(0.75))
                        }
                        Text("已用 \(formatBytes(sub.used)) / \(sub.total > 0 ? formatBytes(sub.total) : "不限量")")
                            .font(.system(size: 10))
                            .foregroundColor(.white.opacity(0.6))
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
                        .foregroundColor(.white.opacity(0.85))
                        .lineLimit(1)
                }
                Text("日均可用 \(dailyBudgetText)")
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.75))
                Text(forecastText)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(forecastColor)
                Text(expireLine)
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.6))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                if sub.stale, let error = sub.error, !error.isEmpty {
                    Text("刷新失败：\(error)（显示缓存）")
                        .font(.system(size: 10))
                        .foregroundColor(.orange)
                        .lineLimit(3)
                }
            } else {
                Text(sub.error ?? "未获取到流量")
                    .font(.system(size: 12))
                    .foregroundColor(.orange)
                    .lineLimit(4)
                    .padding(.vertical, 12)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    var ring: some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.25), lineWidth: 6)
            Circle()
                .trim(from: 0, to: max(0.001, sub.remainRatio))
                .stroke(color, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text("\(Int((sub.remainRatio * 100).rounded()))%")
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(color)
        }
        .frame(width: 46, height: 46)
    }

    var bars: some View {
        let values = sub.history.count == 7 ? sub.history : [Int64](repeating: -1, count: 7)
        let maxValue = max(1, values.max() ?? 1)
        return HStack(alignment: .bottom, spacing: 3) {
            ForEach(Array(values.enumerated()), id: \.offset) { index, value in
                RoundedRectangle(cornerRadius: 2)
                    .fill(color.opacity(value < 0 ? 0.15 : (index == 6 ? 1 : 0.55)))
                    .frame(width: 7,
                           height: value <= 0 ? 3 : max(4, 18 * CGFloat(value) / CGFloat(maxValue)))
            }
        }
        .frame(height: 18, alignment: .bottom)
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

    var expireDays: Int? {
        guard sub.expire > 0 else { return nil }
        return Int(ceil(Double(sub.expire) - Date().timeIntervalSince1970) / 86400)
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
        if values.isEmpty { return ("用量统计中…", .white.opacity(0.6)) }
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
        var parts: [String] = []
        if let e = expireDays {
            parts.append(e >= 0 ? "到期 \(e) 天" : "已到期")
        } else {
            parts.append("长期有效")
        }
        if let r = resetDays {
            parts.append(r == 0 ? "今日重置" : "\(r) 天后重置")
        } else {
            parts.append("不重置")
        }
        return parts.joined(separator: " · ")
    }

    var statusText: String {
        if sub.stale { return "缓存" }
        if !sub.ok { return "失败" }
        if let e = expireDays, e <= 0 { return "已到期" }
        if sub.total > 0 && sub.remainRatio <= 0.2 { return "偏低" }
        if let e = expireDays, e <= 7 { return "偏低" }
        return "正常"
    }

    var statusColor: Color {
        statusText == "已到期" || statusText == "失败" ? .red : .orange
    }
}
