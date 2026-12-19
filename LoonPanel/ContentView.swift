import SwiftUI
import WidgetKit

struct ContentView: View {
    @State private var data: PanelData? = Store.load()
    @State private var subs: [SubInfo] = []
    @State private var loading = false
    @State private var showSettings = false
    @AppStorage("maskIP", store: Store.defaults) private var maskIP = true
    @AppStorage("subURL1") private var subURL1 = ""
    @AppStorage("subURL2") private var subURL2 = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let data = data {
                        HeaderView(data: data, mask: maskIP, showScoreBar: true)
                            .padding(10)
                            .background(Color(.secondarySystemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        ipSection(data)
                        riskSection(data)
                        serviceSection(title: "AI 检测", count: "\(data.aiOk)/\(data.ai.count) 可用",
                                       items: data.ai, columns: 3)
                        serviceSection(title: "流媒体", count: "\(data.streamOk)/\(data.stream.count) 可看",
                                       items: data.stream, columns: 3)
                    } else {
                        Text(loading ? "检测中…" : "暂无数据，下拉刷新")
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 60)
                    }
                    if !subs.isEmpty { subSection }
                }
                .padding(16)
            }
            .navigationTitle("LoonPanel")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        Task { await refresh() }
                    } label: {
                        if loading { ProgressView() } else { Image(systemName: "arrow.clockwise") }
                    }
                    .disabled(loading)
                }
            }
            .refreshable { await refresh() }
            .sheet(isPresented: $showSettings) {
                SettingsView(maskIP: $maskIP, subURL1: $subURL1, subURL2: $subURL2)
            }
            .task { await refresh() }
        }
    }

    func ipSection(_ data: PanelData) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("双栈")
                .font(.system(size: 13, weight: .semibold))
            HStack(alignment: .top, spacing: 12) {
                VStack(spacing: 5) {
                    IPBadge(ip: data.localV4, v6: false, mask: maskIP)
                    IPBadge(ip: data.localV6, v6: true, mask: maskIP)
                }
                VStack(spacing: 5) {
                    IPBadge(ip: data.nodeV4, v6: false, mask: maskIP)
                    IPBadge(ip: data.nodeV6, v6: true, mask: maskIP)
                }
            }
        }
        .padding(10)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    func riskSection(_ data: PanelData) -> some View {
        let risks = data.risks.isEmpty ? RiskItem.placeholders : data.risks
        let worst = risks.filter { $0.level < 4 }.max { $0.level < $1.level }
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("风险检测")
                    .font(.system(size: 13, weight: .semibold))
                Spacer()
                if let worst = worst {
                    Pill(text: "最严重 \(worst.name) \(worst.text)", color: worst.color, fontSize: 10)
                }
            }
            HStack(alignment: .top, spacing: 16) {
                VStack(spacing: 4) {
                    ForEach(Array(risks.prefix(4))) { RiskRow(item: $0) }
                }
                VStack(spacing: 4) {
                    ForEach(Array(risks.dropFirst(4))) { RiskRow(item: $0) }
                }
            }
        }
        .padding(10)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    func serviceSection(title: String, count: String, items: [ServiceItem], columns: Int) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).font(.system(size: 13, weight: .semibold))
                Spacer()
                Text(count).font(.system(size: 11)).foregroundColor(.secondary)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: columns), spacing: 8) {
                ForEach(items) { ServicePill(item: $0) }
            }
        }
        .padding(10)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    var subSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("订阅流量").font(.system(size: 13, weight: .semibold))
            ForEach(subs) { sub in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(sub.name).font(.system(size: 13, weight: .semibold))
                        Spacer()
                        if sub.ok {
                            Text("剩余 \(formatBytes(sub.remaining))")
                                .font(.system(size: 13, weight: .bold))
                        } else {
                            Text("未获取").font(.system(size: 12)).foregroundColor(.secondary)
                        }
                    }
                    if sub.ok {
                        ProgressView(value: sub.ratio)
                        Text("已用 \(formatBytes(sub.used)) / \(formatBytes(sub.total))\(expireText(sub))")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                }
                .padding(10)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    func expireText(_ sub: SubInfo) -> String {
        guard sub.expire > 0 else { return " · 长期有效" }
        let days = Int((Date(timeIntervalSince1970: TimeInterval(sub.expire)).timeIntervalSinceNow) / 86400)
        return days >= 0 ? " · 到期 \(days) 天" : " · 已到期"
    }

    func refresh() async {
        loading = true
        data = await Task { await Fetcher.fetchAll() }.value
        await refreshSubs()
        WidgetCenter.shared.reloadAllTimelines()
        loading = false
    }

    func refreshSubs() async {
        var out: [SubInfo] = []
        if !subURL1.isEmpty { out.append(await Fetcher.subInfo(name: "订阅 1", url: subURL1)) }
        if !subURL2.isEmpty { out.append(await Fetcher.subInfo(name: "订阅 2", url: subURL2)) }
        subs = out
    }
}
