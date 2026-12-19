import SwiftUI
import WebKit

enum RiskSite {
    static func url(for name: String) -> URL {
        switch name {
        case "ProxyCheck": return URL(string: "https://proxycheck.io/")!
        case "IPPure": return URL(string: "https://my.ippure.com/")!
        case "IPApi": return URL(string: "https://ipapi.is/")!
        case "XBuding": return URL(string: "https://ip.xbuding.com/")!
        case "HProxy": return URL(string: "https://hproxy.com/")!
        case "IPRegistry": return URL(string: "https://ipregistry.co/")!
        case "Net.Coffee": return URL(string: "https://ip.net.coffee/")!
        case "IPFinal": return URL(string: "https://ipfinal.com/")!
        default: return URL(string: "about:blank")!
        }
    }
}

struct RiskSitesView: View {
    var risks: [RiskItem]

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                ForEach(risks) { item in
                    NavigationLink {
                        WebPageView(title: item.name, url: RiskSite.url(for: item.name))
                    } label: {
                        HStack(spacing: 10) {
                            Text(item.name)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.primary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                                .frame(width: 130, height: 30)
                                .background(Color(.tertiarySystemBackground))
                                .clipShape(Capsule())
                            Spacer()
                            Pill(text: item.text, color: item.color, fontSize: 12, width: 96)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.secondary)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
                Text("点任意一行在 App 内打开网站，测的是当前出口 IP。")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 4)
            }
            .padding(16)
        }
        .navigationTitle("风险检测")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct WebPageView: View {
    var title: String
    var url: URL
    @State private var reloadCount = 0
    @State private var progress: Double = 0
    @State private var loading = true

    var body: some View {
        VStack(spacing: 0) {
            if loading {
                ProgressView(value: min(max(progress, 0.05), 1))
                    .progressViewStyle(.linear)
            }
            WebView(url: url, reloadCount: reloadCount,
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
    @Binding var progress: Double
    @Binding var loading: Bool

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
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
