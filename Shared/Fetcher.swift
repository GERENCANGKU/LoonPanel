import Foundation

enum Fetcher {
    static let ua = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"

    static func request(_ url: String, timeout: TimeInterval = 12, method: String = "GET",
                        headers: [String: String] = [:], body: Data? = nil) async -> (Data, Int)? {
        guard let u = URL(string: url) else { return nil }
        var req = URLRequest(url: u, timeoutInterval: timeout)
        req.httpMethod = method
        req.setValue(ua, forHTTPHeaderField: "User-Agent")
        req.setValue("application/json, text/plain, */*", forHTTPHeaderField: "Accept")
        req.cachePolicy = .reloadIgnoringLocalCacheData
        for (k, v) in headers { req.setValue(v, forHTTPHeaderField: k) }
        req.httpBody = body
        let cfg = URLSessionConfiguration.ephemeral
        cfg.timeoutIntervalForRequest = timeout
        cfg.requestCachePolicy = .reloadIgnoringLocalCacheData
        do {
            let (data, resp) = try await URLSession(configuration: cfg).data(for: req)
            return (data, (resp as? HTTPURLResponse)?.statusCode ?? 0)
        } catch { return nil }
    }

    static func json(_ url: String, timeout: TimeInterval = 12) async -> [String: Any]? {
        guard let (data, code) = await request(url, timeout: timeout), code >= 200, code < 400 else { return nil }
        return (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
    }

    static func text(_ url: String, timeout: TimeInterval = 12) async -> (String, Int)? {
        guard let (data, code) = await request(url, timeout: timeout) else { return nil }
        return (String(data: data, encoding: .utf8) ?? "", code)
    }

    static func num(_ v: Any?) -> Double? {
        if let n = v as? NSNumber { return n.doubleValue }
        if let s = v as? String { return Double(s) }
        return nil
    }

    static func parseTrace(_ t: String) -> [String: String]? {
        var o: [String: String] = [:]
        for line in t.split(separator: "\n") {
            let parts = line.split(separator: "=", maxSplits: 1).map(String.init)
            if parts.count == 2 { o[parts[0]] = parts[1] }
        }
        return o["ip"] != nil ? o : nil
    }

    static func trace(_ url: String) async -> [String: String]? {
        guard let (t, code) = await text(url, timeout: 10), code >= 200, code < 400 else { return nil }
        return parseTrace(t)
    }

    // MARK: 主流程

    static func fetchAll() async -> PanelData {
        var data = PanelData()
        async let mainTask = json("https://my.ippure.com/v1/info")
        async let reportTask = json("https://ipx.al/api/report/self", timeout: 15)
        async let localTask = localIPs()
        async let nodeV6Task = plainIP("https://api64.ipify.org", v6: true)
        async let aiTask = checkAI()
        async let exitTask = trace("https://www.cloudflare.com/cdn-cgi/trace")
        async let fallbackTask = fallbackIP()

        let main = await mainTask
        let report = await reportTask
        let locals = await localTask
        let nodeV6 = await nodeV6Task
        let ai = await aiTask
        let exit = await exitTask
        let fallback = await fallbackTask

        var fraud: Int? = nil
        if let m = main, let ip = m["ip"] as? String {
            data.ip = ip
            data.countryCode = m["countryCode"] as? String ?? ""
            data.city = m["city"] as? String ?? ""
            if let asn = num(m["asn"]) { data.asn = "AS\(Int(asn))" }
            data.org = ((m["asOrganization"] as? String) ?? (m["isp"] as? String) ?? "")
                .components(separatedBy: " - ").first ?? ""
            if let res = m["isResidential"] as? Bool {
                data.typeLabel = res ? "家宽" : "机房/云"
                data.nativeLabel = res ? "原生" : "广播"
            }
            if let f = num(m["fraudScore"]) { fraud = Int(f.rounded()) }
            if ip.contains(":") { data.nodeV6 = ip } else { data.nodeV4 = ip }
        }
        if let r = report {
            if data.ip == "—", let ip = r["ip"] as? String {
                data.ip = ip
                if ip.contains(":") { data.nodeV6 = ip } else { data.nodeV4 = ip }
            }
            if let loc = r["location"] as? [String: Any] {
                if data.countryCode.isEmpty { data.countryCode = loc["country"] as? String ?? "" }
                if data.city.isEmpty { data.city = loc["city"] as? String ?? "" }
            }
            if data.asn.isEmpty, let asn = num(r["asn"]) { data.asn = "AS\(Int(asn))" }
            if data.org.isEmpty {
                data.org = ((r["org"] as? String) ?? "").components(separatedBy: " - ").first ?? ""
            }
            if let health = r["health"] as? [String: Any], let s = num(health["score"]) {
                data.score = Int(s.rounded())
                data.grade = health["grade"] as? String ?? ""
            }
            if let type = r["type"] as? [String: Any], let v = type["verdict"] as? String, data.typeLabel.isEmpty {
                data.typeLabel = ["hosting": "机房/云", "residential": "家宽", "mobile": "移动",
                                  "corporate": "企业"][v] ?? "未知类型"
            }
            if let nat = r["native"] as? [String: Any], let v = nat["verdict"] as? String, data.nativeLabel.isEmpty {
                data.nativeLabel = ["native": "原生", "broadcast": "广播"][v] ?? "未知"
            }
            if let net = r["network"] as? [String: Any], let h = num(net["humanPct"]) {
                data.humanPct = h
            }
            if let cats = r["categories"] as? [[String: Any]] {
                func hits(_ k: String) -> Int? {
                    for c in cats where (c["key"] as? String) == k {
                        if let h = num(c["hits"]) { return Int(h) }
                    }
                    return nil
                }
                if let a = hits("anon"), let b = hits("bl"), let n = hits("net") {
                    data.riskLine = "风险：匿名 \(a) · 黑名单 \(b) · 网络 \(n)"
                }
            }
        }
        if data.ip == "—" {
            if let ip = exit?["ip"] {
                data.ip = ip
                if ip.contains(":") { data.nodeV6 = ip } else { data.nodeV4 = ip }
            } else if let ip = fallback {
                data.ip = ip
                if ip.contains(":") { data.nodeV6 = ip } else { data.nodeV4 = ip }
            }
            if data.countryCode.isEmpty, let loc = exit?["loc"] { data.countryCode = loc }
        }
        data.localV4 = locals.0
        data.localV6 = locals.1
        if data.nodeV6 == nil { data.nodeV6 = nodeV6 }
        data.ai = ai
        let exitLoc = exit?["loc"] ?? (data.countryCode.isEmpty ? nil : data.countryCode)
        async let streamTask = checkStream(exitLoc: exitLoc)
        if data.ip != "—" {
            async let riskTask = checkRisk(ip: data.ip, fraud: fraud)
            data.risks = await riskTask
        } else {
            data.risks = RiskItem.placeholders
        }
        data.stream = await streamTask
        data.updatedAt = Date()
        Store.save(data)
        return data
    }

    static func plainIP(_ url: String, v6: Bool) async -> String? {
        guard let (t, _) = await text(url) else { return nil }
        let ip = t.trimmingCharacters(in: .whitespacesAndNewlines)
            .components(separatedBy: .whitespaces).first ?? ""
        guard !ip.isEmpty, ip.contains(":") == v6 else { return nil }
        return ip
    }

    static func fallbackIP() async -> String? {
        for url in ["https://api.ipify.org", "https://api.ip.sb/ip", "https://ifconfig.me/ip"] {
            if let ip = await plainIP(url, v6: false) { return ip }
            if let ip = await plainIP(url, v6: true) { return ip }
        }
        if let j = await json("https://ipinfo.io/json", timeout: 10),
           let ip = j["ip"] as? String { return ip }
        return nil
    }

    static func localIPs() async -> (String?, String?) {
        var v4: String? = nil
        if let j = await json("https://myip.ipip.net/json"),
           let d = j["data"] as? [String: Any], let ip = d["ip"] as? String, !ip.contains(":") {
            v4 = ip
        }
        var v6: String? = nil
        if let tr = await trace("https://www.qualcomm.cn/cdn-cgi/trace"), let ip = tr["ip"] {
            if ip.contains(":") { v6 = ip } else if v4 == nil { v4 = ip }
        }
        return (v4, v6)
    }

    // MARK: 风险检测

    static func checkRisk(ip: String, fraud: Int?) async -> [RiskItem] {
        let enc = ip.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? ip
        async let ncTask = json("https://ip.net.coffee/api/iprisk/\(enc)", timeout: 10)
        let nc = await ncTask

        async let ippure: RiskItem = {
            if let f = fraud { return .graded("IPPure", f) }
            if let j = await json("https://my.ippure.com/v1/info", timeout: 10),
               let f = num(j["fraudScore"]) { return .graded("IPPure", Int(f.rounded())) }
            return .undetected("IPPure")
        }()
        async let ipapi: RiskItem = {
            var ab = nc?["abuser_score"] as? String
            if ab == nil {
                let q = ip.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ip
                if let j = await json("https://api.ipapi.is/?q=\(q)", timeout: 10),
                   let company = j["company"] as? [String: Any] {
                    ab = company["abuser_score"] as? String
                }
            }
            guard let s = ab,
                  let re = try? NSRegularExpression(pattern: "([0-9.]+)\\s*\\(([^)]+)\\)"),
                  let m = re.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)),
                  let r1 = Range(m.range(at: 1), in: s), let r2 = Range(m.range(at: 2), in: s),
                  let v = Double(s[r1]) else { return .undetected("IPApi") }
            let lvRaw = String(s[r2]).trimmingCharacters(in: .whitespaces)
            let pct = String(format: "%.2f%%", (v * 10000).rounded() / 100)
            if lvRaw.localizedCaseInsensitiveContains("Very High") {
                return RiskItem(name: "IPApi", text: "极高 (\(pct))", level: 2)
            }
            if lvRaw.localizedCaseInsensitiveContains("High") {
                return RiskItem(name: "IPApi", text: "高 (\(pct))", level: 2)
            }
            if lvRaw.localizedCaseInsensitiveContains("Elevated") {
                return RiskItem(name: "IPApi", text: "中 (\(pct))", level: 1)
            }
            return RiskItem(name: "IPApi", text: "低 (\(pct))", level: 0)
        }()
        async let proxycheck: RiskItem = {
            if let j = await json("https://proxycheck.io/v2/\(enc)?vpn=1&risk=1", timeout: 10),
               (j["status"] as? String) == "ok",
               let node = j[ip] as? [String: Any], let r = num(node["risk"]) {
                return .graded("ProxyCheck", Int(r.rounded()))
            }
            return .undetected("ProxyCheck")
        }()
        async let hproxy: RiskItem = {
            if let j = await json("https://hproxy.com/api/ip/\(enc)"),
               let dc = j["is_datacenter"] as? Bool {
                return dc ? RiskItem(name: "HProxy", text: "机房", level: 1)
                          : RiskItem(name: "HProxy", text: "低危", level: 0)
            }
            return .undetected("HProxy")
        }()
        async let ipregistry: RiskItem = {
            func verdict(_ s: [String: Any]) -> RiskItem {
                func flag(_ k: String) -> Bool { (s[k] as? Bool) ?? false }
                if flag("is_threat") || flag("is_abuser") || flag("is_attacker") {
                    return RiskItem(name: "IPRegistry", text: "威胁", level: 3)
                }
                if flag("is_tor") { return RiskItem(name: "IPRegistry", text: "Tor", level: 3) }
                if flag("is_proxy") || flag("is_vpn") {
                    return RiskItem(name: "IPRegistry", text: flag("is_vpn") ? "VPN" : "代理", level: 1)
                }
                return RiskItem(name: "IPRegistry", text: "低危", level: 0)
            }
            if let j = await json("https://api.ipregistry.co/\(enc)?key=tryout&fields=security"),
               let s = j["security"] as? [String: Any] {
                return verdict(s)
            }
            if let nc = nc { return verdict(nc) }
            return .undetected("IPRegistry")
        }()
        async let netcoffee: RiskItem = {
            guard let nc = nc else { return .undetected("Net.Coffee") }
            if let ts = num(nc["trust_score"]) {
                let v = Int(ts.rounded())
                if v >= 70 { return RiskItem(name: "Net.Coffee", text: "可信 (\(v))", level: 0) }
                if v >= 50 { return RiskItem(name: "Net.Coffee", text: "一般 (\(v))", level: 1) }
                if v >= 30 { return RiskItem(name: "Net.Coffee", text: "高危 (\(v))", level: 2) }
                return RiskItem(name: "Net.Coffee", text: "极高 (\(v))", level: 3)
            }
            func flag(_ k: String) -> Bool { (nc[k] as? Bool) ?? false }
            if flag("is_tor") || flag("is_abuser") {
                return RiskItem(name: "Net.Coffee", text: flag("is_tor") ? "Tor" : "滥用", level: 3)
            }
            if flag("is_vpn") || flag("is_proxy") {
                return RiskItem(name: "Net.Coffee", text: flag("is_vpn") ? "VPN" : "代理", level: 1)
            }
            return .undetected("Net.Coffee")
        }()
        async let xbuding: RiskItem = {
            if let j = await json("https://ip.xbuding.com/api/ip/\(enc)", timeout: 10),
               (j["ok"] as? Bool) == true,
               let report = j["report"] as? [String: Any], let r = num(report["riskScore"]) {
                return .graded("XBuding", Int(r.rounded()))
            }
            return .undetected("XBuding")
        }()
        async let ipfinal: RiskItem = {
            guard let (svg, _) = await text("https://api.ipfinal.com/ip-card/card.svg?theme=dark&lang=zh") else {
                return .undetected("IPFinal")
            }
            let patterns = [
                "纯净度[^0-9]{0,60}?(\\d{1,3})(?:\\.\\d+)?\\s*(?:\\/|分|%)",
                ">\\s*(\\d{1,3})(?:\\.\\d+)?\\s*\\/\\s*100\\s*<",
                "纯净度[\\s\\S]{0,300}?>(\\d{1,3})(?:\\.\\d+)?<",
            ]
            for p in patterns {
                guard let re = try? NSRegularExpression(pattern: p),
                      let m = re.firstMatch(in: svg, range: NSRange(svg.startIndex..., in: svg)),
                      let r = Range(m.range(at: 1), in: svg),
                      let v = Double(svg[r]), v >= 0, v <= 100 else { continue }
                return .graded("IPFinal", Int((100 - v).rounded()))
            }
            return .undetected("IPFinal")
        }()

        let items = await [proxycheck, ippure, ipapi, xbuding, hproxy, ipregistry, netcoffee, ipfinal]
        return items
    }

    // MARK: AI 检测

    struct AIService { var name: String; var url: String; var provider: String }
    static let aiServices: [AIService] = [
        .init(name: "ChatGPT", url: "https://chatgpt.com/cdn-cgi/trace", provider: "openai"),
        .init(name: "OpenAI", url: "https://api.openai.com/cdn-cgi/trace", provider: "openai"),
        .init(name: "Claude", url: "https://claude.ai/cdn-cgi/trace", provider: "anthropic"),
        .init(name: "Anthropic", url: "https://api.anthropic.com/cdn-cgi/trace", provider: "anthropic"),
        .init(name: "Grok", url: "https://grok.com/cdn-cgi/trace", provider: "xai"),
        .init(name: "Perplexity", url: "https://www.perplexity.ai/cdn-cgi/trace", provider: "perplexity"),
        .init(name: "Poe", url: "https://poe.com/cdn-cgi/trace", provider: "poe"),
        .init(name: "Muse", url: "meta", provider: "meta"),
        .init(name: "Gemini", url: "gemini", provider: "google"),
    ]
    static let aiBlocked: [String: [String]] = [
        "openai": ["CN", "HK", "MO", "RU", "BY", "IR", "KP", "SY", "CU"],
        "anthropic": ["CN", "HK", "MO", "RU", "BY", "IR", "KP", "SY", "CU"],
        "xai": ["CN", "RU", "IR", "KP", "SY", "CU"],
        "perplexity": ["CN", "RU", "IR", "KP", "SY", "CU"],
        "poe": ["CN", "RU", "IR", "KP", "SY", "CU"],
        "google": ["CN", "RU", "BY", "IR", "KP", "SY", "CU"],
        "meta": ["CN"],
    ]

    static func checkAI() async -> [ServiceItem] {
        await withTaskGroup(of: (Int, ServiceItem).self) { group in
            for (i, s) in aiServices.enumerated() {
                group.addTask { (i, await checkOneAI(s)) }
            }
            var out = [ServiceItem](repeating: ServiceItem(name: "", status: "unknown"), count: aiServices.count)
            for await (i, item) in group { out[i] = item }
            return out
        }
    }

    static func checkOneAI(_ s: AIService) async -> ServiceItem {
        if s.url == "meta" {
            var status: String? = nil
            if let (t, code) = await text("https://www.meta.ai/", timeout: 10) {
                if code == 200 {
                    if t.range(of: "not available in your (region|country)", options: [.regularExpression, .caseInsensitive]) != nil {
                        status = "blocked"
                    } else if t.contains("Meta AI") || t.contains("meta.ai") {
                        status = "ok"
                    } else if t.range(of: "verify you are human|captcha|unusual traffic|just a moment",
                                      options: [.regularExpression, .caseInsensitive]) != nil {
                        status = "blocked"
                    } else { status = "unknown" }
                } else if code == 403 || code == 429 {
                    status = t.range(of: "not available in your (region|country)",
                                     options: [.regularExpression, .caseInsensitive]) != nil ? "blocked" : "blocked"
                }
            }
            if status == "ok" { return ServiceItem(name: s.name, status: "ok") }
            if status == "blocked" { return ServiceItem(name: s.name, status: "blocked") }
            if let (_, code) = await request("https://www.meta.ai/favicon.ico", timeout: 10), code == 200 {
                return ServiceItem(name: s.name, status: "ok")
            }
            return ServiceItem(name: s.name, status: status ?? "unreachable")
        }
        if s.url == "gemini" {
            let rpcs = [
                ("FdrFJe", "f.req=[[[\"FdrFJe\",\"[\\\"root\\\"]\",null,\"generic\"]]]"),
                ("K4WWud", "f.req=[[[\"K4WWud\",\"[[0],[\\\"en-US\\\"]]\",null,\"generic\"]]]"),
            ]
            for (name, body) in rpcs {
                if let (data, code) = await request(
                    "https://gemini.google.com/_/BardChatUi/data/batchexecute", timeout: 8,
                    method: "POST",
                    headers: ["Content-Type": "application/x-www-form-urlencoded;charset=UTF-8",
                              "accept-language": "en-US"],
                    body: Data(body.utf8)), code != 400, code != 403 {
                    let t = String(data: data, encoding: .utf8) ?? ""
                    if t.contains("unusual traffic") || t.contains("异常流量") {
                        return ServiceItem(name: s.name, status: "blocked")
                    }
                    if t.contains(name) { return ServiceItem(name: s.name, status: "ok") }
                }
            }
            if let (t, code) = await text("https://gemini.google.com/app") {
                if code == 302 || code == 403 || code == 429 {
                    return ServiceItem(name: s.name, status: "blocked")
                }
                if code == 200 {
                    if t.contains("unusual traffic") || t.contains("异常流量") {
                        return ServiceItem(name: s.name, status: "blocked")
                    }
                    if t.contains("Gemini") { return ServiceItem(name: s.name, status: "ok") }
                }
            }
            if let j = await json("https://ipinfo.io/json", timeout: 10),
               let country = j["country"] as? String {
                let blocked = (aiBlocked[s.provider] ?? []).contains(country)
                return ServiceItem(name: s.name, status: blocked ? "inferred-blocked" : "inferred-ok")
            }
            return ServiceItem(name: s.name, status: "unknown")
        }
        guard let o = await trace(s.url) else {
            return ServiceItem(name: s.name, status: "unreachable")
        }
        let blocked = (aiBlocked[s.provider] ?? []).contains(o["loc"] ?? "")
        return ServiceItem(name: s.name, status: blocked ? "blocked" : "ok")
    }

    // MARK: 流媒体检测

    struct StreamService {
        var name: String; var fav: String; var white: Bool; var list: [String]; var traceURL: String? = nil
    }
    static let streamServices: [StreamService] = [
        .init(name: "Netflix", fav: "https://www.netflix.com/favicon.ico", white: false, list: ["CN", "RU", "KP", "SY"]),
        .init(name: "YouTube", fav: "https://www.youtube.com/favicon.ico", white: false, list: ["CN", "KP", "IR", "TM"]),
        .init(name: "Disney+", fav: "https://www.disneyplus.com/favicon.ico", white: false, list: ["CN", "RU", "BY", "KP", "IR", "SY", "CU"]),
        .init(name: "Prime", fav: "https://www.primevideo.com/favicon.ico", white: false, list: ["CN", "RU", "BY", "KP", "IR", "SY", "CU"]),
        .init(name: "Max", fav: "https://www.hbomax.com/favicon.ico", white: true,
              list: ["US", "GB", "DE", "FR", "IT", "ES", "NL", "SE", "NO", "DK", "FI", "PL", "PT", "TR",
                     "JP", "KR", "TW", "HK", "SG", "AU", "NZ", "CA", "MX", "BR", "AR", "CL", "CO",
                     "IN", "ID", "MY", "PH", "TH", "VN"]),
        .init(name: "Hulu", fav: "https://www.hulu.com/favicon.ico", white: true, list: ["US"]),
        .init(name: "Spotify", fav: "https://open.spotify.com/favicon.ico", white: false, list: ["CN", "RU", "BY", "KP", "IR", "SY", "CU"]),
        .init(name: "TikTok", fav: "https://www.tiktok.com/favicon.ico", white: false, list: ["CN", "HK", "IN", "AF", "KP"]),
        .init(name: "Crunchy", fav: "https://www.crunchyroll.com/favicon.ico", white: false,
              list: ["CN", "RU", "BY", "KP"], traceURL: "https://www.crunchyroll.com/cdn-cgi/trace"),
        .init(name: "巴哈", fav: "https://ani.gamer.com.tw/favicon.ico", white: true,
              list: ["TW"], traceURL: "https://ani.gamer.com.tw/cdn-cgi/trace"),
        .init(name: "Abema", fav: "https://abema.tv/favicon.ico", white: true, list: ["JP"]),
        .init(name: "BBC", fav: "https://www.bbc.co.uk/favicon.ico", white: true, list: ["GB"]),
    ]

    static func checkStream(exitLoc: String?) async -> [ServiceItem] {
        await withTaskGroup(of: (Int, ServiceItem).self) { group in
            for (i, s) in streamServices.enumerated() {
                group.addTask {
                    async let reach = request(s.fav + "?_=\(Int.random(in: 0...999999))", timeout: 10)
                    async let own: [String: String]? = {
                        guard let u = s.traceURL else { return nil }
                        return await trace(u)
                    }()
                    let reached = await reach != nil
                    let ownLoc = await own?["loc"]
                    let loc = ownLoc ?? exitLoc
                    if !reached { return (i, ServiceItem(name: s.name, status: "unreachable")) }
                    guard let loc = loc else { return (i, ServiceItem(name: s.name, status: "unknown")) }
                    let inArea = s.white ? s.list.contains(loc) : !s.list.contains(loc)
                    return (i, ServiceItem(name: s.name, status: inArea ? "ok" : "blocked"))
                }
            }
            var out = [ServiceItem](repeating: ServiceItem(name: "", status: "unknown"), count: streamServices.count)
            for await (i, item) in group { out[i] = item }
            return out
        }
    }

    // MARK: 订阅流量

    static func subInfo(name: String, url: String) async -> SubInfo {
        var info = SubInfo(name: name)
        guard !url.trimmingCharacters(in: .whitespaces).isEmpty,
              let u = URL(string: url.trimmingCharacters(in: .whitespaces)) else { return info }
        var req = URLRequest(url: u, timeoutInterval: 10)
        req.setValue("clash.meta", forHTTPHeaderField: "User-Agent")
        let cfg = URLSessionConfiguration.ephemeral
        cfg.timeoutIntervalForRequest = 10
        guard let (_, resp) = try? await URLSession(configuration: cfg).data(for: req),
              let http = resp as? HTTPURLResponse,
              let header = http.value(forHTTPHeaderField: "subscription-userinfo") else { return info }
        var up: Int64 = 0, down: Int64 = 0
        for part in header.split(separator: ";") {
            let kv = part.split(separator: "=", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
            guard kv.count == 2, let v = Int64(kv[1]) else { continue }
            switch kv[0] {
            case "upload": up = v
            case "download": down = v
            case "total": info.total = v
            case "expire": info.expire = v
            default: break
            }
        }
        info.used = up + down
        info.ok = info.total > 0
        return info
    }
}
