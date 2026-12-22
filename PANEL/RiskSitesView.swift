import SwiftUI
import UIKit
import WebKit

enum RiskSite {
    static func url(for name: String) -> URL {
        switch name {
        case "ProxyCheck": return URL(string: "https://proxycheck.io/")!
        case "IPPure": return URL(string: "https://ippure.com/")!
        case "IPApi": return URL(string: "https://ipapi.is/")!
        case "XBuding": return URL(string: "https://ip.xbuding.com/")!
        case "HProxy": return URL(string: "https://hproxy.com/")!
        case "IPRegistry": return URL(string: "https://ipregistry.co/")!
        case "Net.Coffee": return URL(string: "https://ip.net.coffee/")!
        case "IPFinal": return URL(string: "https://ipfinal.com/")!
        case "IP透视": return URL(string: "https://www.iptoushi.com/")!
        case "IPX": return URL(string: "https://ipx.al/")!
        case "CleanIP": return URL(string: "https://cleanip.io/")!
        case "IP.SB": return URL(string: "https://ip.sb/")!
        default: return URL(string: "about:blank")!
        }
    }
}

struct RiskSitesView: View {
    var risks: [RiskItem]
    var extraRisks: [RiskItem] = RiskItem.extraPlaceholders
    @AppStorage("fetchMode", store: Store.defaults) private var fetchMode = "plugin"
    @State private var showLoonError = false
    @State private var showProxyPicker = false
    @State private var failedApp = ""

    var orderedRisks: [RiskItem] {
        let order = ["ProxyCheck", "IPApi", "HProxy", "IPRegistry",
                     "IPPure", "XBuding", "Net.Coffee", "IPFinal"]
        return risks.sorted {
            (order.firstIndex(of: $0.name) ?? order.count)
                < (order.firstIndex(of: $1.name) ?? order.count)
        }
    }

    // IP透视/IPX 带分数变色，抓不到灰色只显示名称；CleanIP/IP.SB 只打开网页，用渐变色。
    @ViewBuilder
    func siteBackground(for item: RiskItem) -> some View {
        switch item.name {
        case "CleanIP":
            // 官网主题绿渐变
            LinearGradient(
                colors: [
                    Color(red: 0.21, green: 0.77, blue: 0.45),
                    Color(red: 0.21, green: 0.66, blue: 0.32),
                    Color(red: 0.08, green: 0.48, blue: 0.25)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case "IP.SB":
            // 官网 Logo 黑橙渐变
            LinearGradient(
                colors: [
                    Color(red: 0.08, green: 0.08, blue: 0.08),
                    Color(red: 0.26, green: 0.08, blue: 0.03),
                    Color(red: 0.92, green: 0.35, blue: 0.05),
                    Color(red: 0.98, green: 0.45, blue: 0.09)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        default:
            item.color
        }
    }
    var extraSites: [RiskItem] {
        let scored = ["IP透视", "IPX"].map { name in
            extraRisks.first { $0.name == name } ?? RiskItem(name: name, text: "", level: 4)
        }
        return scored + ["CleanIP", "IP.SB"].map {
            RiskItem(name: $0, text: "", level: 4)
        }
    }

    var rows: [[RiskItem]] {
        let items = orderedRisks + extraSites
        return stride(from: 0, to: items.count, by: 2).map {
            Array(items[$0..<min($0 + 2, items.count)])
        }
    }

    func openProxy(_ scheme: String, name: String) {
        if let url = URL(string: scheme) {
            UIApplication.shared.open(url) { ok in
                if !ok { failedApp = name; showLoonError = true }
            }
        } else { failedApp = name; showLoonError = true }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                    HStack(spacing: 10) {
                        ForEach(row) { item in
                            NavigationLink {
                                WebPageView(title: item.name, url: RiskSite.url(for: item.name),
                                            direct: fetchMode == "direct")
                            } label: {
                                Text(item.text.isEmpty ? item.name : "\(item.name) · \(item.text)")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(.white)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.6)
                                    .padding(.horizontal, 8)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 40)
                                    .background(siteBackground(for: item))
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                            .frame(maxWidth: .infinity)
                        }
                        ForEach(0..<(2 - row.count), id: \.self) { _ in
                            Color.clear
                                .frame(maxWidth: .infinity)
                                .frame(height: 40)
                        }
                    }
                }
                Text(fetchMode == "direct"
                     ? "直接联网模式：点任意按钮在 App 内打开网站，不经插件，测的是当前规则出口 IP。"
                     : "点任意按钮在 App 内打开网站，测的是插件所选策略组的出口 IP。")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 4)
                Button {
                    showProxyPicker = true
                } label: {
                    Label("打开代理软件", systemImage: "arrow.up.forward.app")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(Color(red: 0.35, green: 0.05, blue: 0.20))
                        .frame(maxWidth: .infinity)
                        .frame(height: 40)
                        .background(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.99, green: 0.90, blue: 0.95),
                                    Color(red: 0.98, green: 0.71, blue: 0.82),
                                    Color(red: 0.94, green: 0.38, blue: 0.57)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .padding(.top, 2)
            }
            .padding(16)
        }
        .navigationTitle("风险检测")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("打开代理软件", isPresented: $showProxyPicker, titleVisibility: .visible) {
            Button("Loon") { openProxy("loon://", name: "Loon") }
            Button("Egern") { openProxy("egern://", name: "Egern") }
            Button("Shadowrocket") { openProxy("shadowrocket://", name: "Shadowrocket") }
            Button("Quantumult X") { openProxy("quantumult-x://", name: "Quantumult X") }
            Button("取消", role: .cancel) { }
        }
        .alert("打不开\(failedApp)", isPresented: $showLoonError) {
            Button("好", role: .cancel) { }
        } message: {
            Text("请确认已安装。")
        }
    }
}

struct WebPageView: View {
    var title: String
    var url: URL
    var direct: Bool = false
    @State private var reloadCount = 0
    @State private var progress: Double = 0
    @State private var loading = true

    var body: some View {
        VStack(spacing: 0) {
            if loading {
                ProgressView(value: min(max(progress, 0.05), 1))
                    .progressViewStyle(.linear)
            }
            WebView(url: url, reloadCount: reloadCount, direct: direct,
                    progress: $progress, loading: $loading)
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    reloadCount += 1
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
            }
        }
    }
}

struct WebView: UIViewRepresentable {
    var url: URL
    var reloadCount: Int
    var direct: Bool = false
    @Binding var progress: Double
    @Binding var loading: Bool

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        if direct {
            // 直接联网：用独立的非持久化数据存储，避免复用插件模式的连接池和缓存，
            // 切模式后打开的页面按当前规则重新走。WKWebView 没有关系统代理的接口，
            // Loon 开 TUN 时出口仍由 Loon 规则决定，关掉 Loon 测真实 IP。
            let store = WKWebsiteDataStore.nonPersistent()
            store.proxyConfigurations = []
            config.websiteDataStore = store
        }
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        let refresh = UIRefreshControl()
        refresh.addTarget(context.coordinator, action: #selector(Coordinator.pullRefresh),
                          for: .valueChanged)
        webView.scrollView.refreshControl = refresh
        context.coordinator.webView = webView
        context.coordinator.observe(webView)
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        context.coordinator.parent = self
        if context.coordinator.lastReload != reloadCount {
            context.coordinator.lastReload = reloadCount
            webView.reload()
        }
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        var parent: WebView
        weak var webView: WKWebView?
        var lastReload = 0
        private var progressObservation: NSKeyValueObservation?
        private var loadingObservation: NSKeyValueObservation?

        init(_ parent: WebView) { self.parent = parent }

        func observe(_ webView: WKWebView) {
            progressObservation = webView.observe(\.estimatedProgress, options: [.new]) { [weak self] view, _ in
                DispatchQueue.main.async { self?.parent.progress = view.estimatedProgress }
            }
            loadingObservation = webView.observe(\.isLoading, options: [.new]) { [weak self] view, _ in
                DispatchQueue.main.async {
                    self?.parent.loading = view.isLoading
                    if !view.isLoading { view.scrollView.refreshControl?.endRefreshing() }
                }
            }
        }

        @objc func pullRefresh() { webView?.reload() }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            webView.scrollView.refreshControl?.endRefreshing()
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!,
                     withError error: Error) {
            webView.scrollView.refreshControl?.endRefreshing()
        }
    }
}
