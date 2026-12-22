import Foundation

enum Fetcher {
    static let ua = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"

    // 抓取模式：plugin=插件分流（跟随系统代理，检测域名由 Loon 插件指到所选策略组）；
    // direct=直接联网（不走系统 HTTP 代理设置，App 直接抓，出口跟随 Loon 规则或真实 IP）
    static var fetchMode: String {
        Store.defaults.string(forKey: "fetchMode") ?? "plugin"
    }

    static let session: URLSession = makeSession(direct: false)
    static let directSession: URLSession = makeSession(direct: true)

    static func makeSession(direct: Bool) -> URLSession {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.timeoutIntervalForRequest = 8
        cfg.timeoutIntervalForResource = 10
        cfg.requestCachePolicy = .reloadIgnoringLocalCacheData
        cfg.httpMaximumConnectionsPerHost = 8
        cfg.waitsForConnectivity = false
        if direct {
            // 明确关掉系统 HTTP/HTTPS/SOCKS 代理（空字典是跟随系统，不能用）；
            // TUN 模式下流量仍会被 Loon 接管，此时出口由 Loon 规则决定，
            // 关掉 Loon 才是真实 IP
            cfg.connectionProxyDictionary = [
                "HTTPEnable": 0,
                "HTTPSEnable": 0,
                "SOCKSEnable": 0,
                "ProxyAutoConfigEnable": 0,
            ]
        }
        return URLSession(configuration: cfg)
    }

    static var activeSession: URLSession {
        fetchMode == "direct" ? directSession : session
    }

    static func request(_ url: String, timeout: TimeInterval = 7, method: String = "GET",
                        headers: [String: String] = [:], body: Data? = nil) async -> (Data, Int)? {
        guard let u = URL(string: url) else { return nil }
        var req = URLRequest(url: u, timeoutInterval: timeout)
        req.httpMethod = method
        req.setValue(ua, forHTTPHeaderField: "User-Agent")
        req.setValue("application/json, text/plain, */*", forHTTPHeaderField: "Accept")
        req.cachePolicy = .reloadIgnoringLocalCacheData
        for (k, v) in headers { req.setValue(v, forHTTPHeaderField: k) }
        req.httpBody = body
        do {
            let (data, resp) = try await activeSession.data(for: req)
            return (data, (resp as? HTTPURLResponse)?.statusCode ?? 0)
        } catch { return nil }
    }

    static func json(_ url: String, timeout: TimeInterval = 7) async -> [String: Any]? {
        guard let (data, code) = await request(url, timeout: timeout), code >= 200, code < 400 else { return nil }
        return (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
    }

    static func text(_ url: String, timeout: TimeInterval = 7) async -> (String, Int)? {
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
        guard let (t, code) = await text(url, timeout: 6), code >= 200, code < 400 else { return nil }
        return parseTrace(t)
    }

    // MARK: 主流程

    enum Section {
        case header(PanelData, Int?, String?)
        case ai([ServiceItem])
        case risks([RiskItem])
        case extraRisks([RiskItem])
        case stream([ServiceItem])
    }

    // includeExtraRisks：按钮页额外两家只在 App 刷新时抓，小组件刷新跳过省请求，
    // 沿用缓存里上一份分数
    static func fetchAll(previous: PanelData? = nil, includeExtraRisks: Bool = true,
                         onUpdate: @MainActor @escaping (PanelData) -> Void = { _ in }) async -> PanelData {
        var current = previous ?? PanelData()
        if current.ai.isEmpty {
            current.ai = aiServices.map { ServiceItem(name: $0.name, status: "unknown") }
        }
        if current.stream.isEmpty {
            current.stream = streamServices.map { ServiceItem(name: $0.name, status: "unknown") }
        }
        if current.risks.isEmpty { current.risks = RiskItem.placeholders }
        if current.extraRisks.isEmpty { current.extraRisks = RiskItem.extraPlaceholders }
        let oldIP = current.ip
        let oldRiskIP = current.mediumHead?.ip ?? oldIP
        var riskIP = oldRiskIP
        var headerOK = false

        await withTaskGroup(of: Section.self) { group in
            group.addTask {
                let (head, fraud, exitLoc) = await fetchHeader()
                return .header(head, fraud, exitLoc)
            }
            group.addTask { .ai(await checkAI()) }
            for await section in group {
                switch section {
                case .header(let head, let fraud, let exitLoc):
                    headerOK = head.ip != "—"
                    // 风险八家查中号头显示的 IP，与官网看到的出口一致；中号缺失时才用顶层 IP
                    if let m = head.mediumHead, m.ip != "—", !m.ip.isEmpty {
                        riskIP = m.ip
                    } else {
                        riskIP = head.ip
                    }
                    if headerOK && oldIP != "—" && head.ip != oldIP {
                        current.stream = streamServices.map { ServiceItem(name: $0.name, status: "unknown") }
                    }
                    if riskIP != "—" && oldRiskIP != "—" && riskIP != oldRiskIP {
                        current.risks = RiskItem.placeholders
                        current.extraRisks = RiskItem.extraPlaceholders
                    }
                    current = applyHeader(current, head)
                    let ip = riskIP
                    group.addTask {
                        .risks(ip != "—" ? await checkRisk(ip: ip, fraud: fraud)
                                         : RiskItem.placeholders)
                    }
                    if includeExtraRisks {
                        group.addTask { .extraRisks(await checkExtraRisks(ip: ip)) }
                    }
                    group.addTask { .stream(await checkStream(exitLoc: exitLoc)) }
                case .ai(let items):
                    current.ai = mergeServices(old: current.ai, new: items,
                                               keepOld: !headerOK || current.ip == oldIP)
                case .risks(let items):
                    current.risks = mergeRisks(old: current.risks, new: items,
                                               keepOld: riskIP == oldRiskIP)
                case .extraRisks(let items):
                    // 头没拿到 IP 时不清空上一份分数，IP 变了才不沿用旧分
                    current.extraRisks = mergeRisks(old: current.extraRisks, new: items,
                                                    keepOld: riskIP == oldRiskIP || riskIP == "—")
                case .stream(let items):
                    current.stream = mergeServices(old: current.stream, new: items,
                                                   keepOld: !headerOK || current.ip == oldIP)
                }
                let snapshot = current
                await onUpdate(snapshot)
            }
        }
        if headerOK {
            current.updatedAt = Date()
            Store.save(current)
        }
        return current
    }

    // 长按中号卡刷新：只更新中号头、双栈、风险八家
    static func fetchMedium(previous: PanelData) async -> PanelData {
        var current = previous
        let (head, fraud, _) = await fetchHeader()
        let oldRiskIP = current.mediumHead?.ip ?? current.ip
        var riskIP = oldRiskIP
        if let m = head.mediumHead, m.ip != "—", !m.ip.isEmpty {
            if m.ip != oldRiskIP {
                current.risks = RiskItem.placeholders
                current.extraRisks = RiskItem.extraPlaceholders
            }
            current.mediumHead = m
            riskIP = m.ip
        }
        if let v = head.localV4 { current.localV4 = v }
        if let v = head.localV6 { current.localV6 = v }
        if let v = head.nodeV4 { current.nodeV4 = v }
        if let v = head.nodeV6 { current.nodeV6 = v }
        if riskIP != "—" && !riskIP.isEmpty {
            async let riskTask = checkRisk(ip: riskIP, fraud: fraud)
            async let extraTask = checkExtraRisks(ip: riskIP)
            let items = await riskTask
            current.risks = mergeRisks(old: current.risks, new: items,
                                       keepOld: riskIP == oldRiskIP)
            current.extraRisks = mergeRisks(old: current.extraRisks, new: await extraTask,
                                            keepOld: riskIP == oldRiskIP)
        }
        current.updatedAt = Date()
        Store.save(current)
        return current
    }

    // 长按大号卡刷新：只更新大号头、AI、流媒体
    static func fetchLarge(previous: PanelData) async -> PanelData {
        var current = previous
        async let headerTask = fetchHeader()
        async let aiTask = checkAI()
        let (head, _, exitLoc) = await headerTask
        if let l = head.largeHead, l.ip != "—", !l.ip.isEmpty {
            current.largeHead = l
        }
        async let streamTask = checkStream(exitLoc: exitLoc)
        let ai = await aiTask
        let stream = await streamTask
        current.ai = mergeServices(old: current.ai, new: ai, keepOld: true)
        current.stream = mergeServices(old: current.stream, new: stream, keepOld: true)
        current.updatedAt = Date()
        Store.save(current)
        return current
    }

    static func applyHeader(_ current: PanelData, _ head: PanelData) -> PanelData {
        var out = current
        if let m = head.mediumHead, m.ip != "—" { out.mediumHead = m }
        if let l = head.largeHead, l.ip != "—" { out.largeHead = l }
        if head.ip != "—" {
            let sameIP = head.ip == current.ip
            out.ip = head.ip
            out.countryCode = head.countryCode.isEmpty && sameIP ? current.countryCode : head.countryCode
            out.city = head.city.isEmpty && sameIP ? current.city : head.city
            out.asn = head.asn.isEmpty && sameIP ? current.asn : head.asn
            out.org = head.org.isEmpty && sameIP ? current.org : head.org
            out.typeLabel = head.typeLabel.isEmpty && sameIP ? current.typeLabel : head.typeLabel
            out.nativeLabel = head.nativeLabel.isEmpty && sameIP ? current.nativeLabel : head.nativeLabel
            out.score = head.score ?? (sameIP ? current.score : nil)
            out.grade = head.grade.isEmpty && sameIP ? current.grade : head.grade
            out.humanPct = head.humanPct ?? (sameIP ? current.humanPct : nil)
            out.riskLine = head.riskLine.isEmpty && sameIP ? current.riskLine : head.riskLine
            out.nodeV4 = head.nodeV4 ?? (sameIP ? current.nodeV4 : nil)
            out.nodeV6 = head.nodeV6 ?? (sameIP ? current.nodeV6 : nil)
        }
        if let v = head.localV4 { out.localV4 = v }
        if let v = head.localV6 { out.localV6 = v }
        return out
    }

    static func mergeRisks(old: [RiskItem], new: [RiskItem], keepOld: Bool) -> [RiskItem] {
        guard keepOld else { return new }
        return new.map { item in
            if item.level >= 4, let prev = old.first(where: { $0.name == item.name }), prev.level < 4 {
                return prev
            }
            return item
        }
    }

    static func mergeServices(old: [ServiceItem], new: [ServiceItem], keepOld: Bool) -> [ServiceItem] {
        guard keepOld else { return new }
        return new.map { item in
            if item.status == "unreachable" || item.status == "unknown",
               let prev = old.first(where: { $0.name == item.name }),
               prev.status == "ok" || prev.status == "blocked" || prev.status.hasPrefix("inferred") {
                return prev
            }
            return item
        }
    }

    static func fetchHeader() async -> (PanelData, Int?, String?) {
        var data = PanelData()
        async let mainTask = json("https://my.ippure.com/v1/info", timeout: 7)
        async let reportTask = json("https://ipx.al/api/report/self", timeout: 8)
        async let localTask = localIPs()
        async let nodeV6Task = plainIP("https://api64.ipify.org", v6: true)
        async let exitTask = trace("https://www.cloudflare.com/cdn-cgi/trace")
        async let fallbackTask = fallbackIP()
        async let backupTask = json("https://ipinfo.io/json", timeout: 6)

        let main = await mainTask
        let report = await reportTask
        let locals = await localTask
        let nodeV6 = await nodeV6Task
        let exit = await exitTask
        let fallback = await fallbackTask
        let backup = await backupTask

        var fraud: Int? = nil
        // 中号头：只用这一套数据
        if let m = main, let ip = m["ip"] as? String, !ip.isEmpty {
            var head = IPHead()
            head.ip = ip
            head.countryCode = m["countryCode"] as? String ?? ""
            head.city = m["city"] as? String ?? ""
            if let asn = num(m["asn"]) { head.asn = "AS\(Int(asn))" }
            head.org = ((m["asOrganization"] as? String) ?? (m["isp"] as? String) ?? "")
                .components(separatedBy: " - ").first ?? ""
            if let res = m["isResidential"] as? Bool {
                head.typeLabel = res ? "家宽" : "机房"
                head.nativeLabel = res ? "原生" : "广播"
            }
            if let f = num(m["fraudScore"]) { fraud = Int(f.rounded()) }
            // 该接口有时不返回 isResidential（如 IPv6 出口），用已有风险接口按这个 IP 补家宽/原生
            if head.typeLabel.isEmpty {
                let enc = ip.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? ip
                if let nc = await json("https://ip.net.coffee/api/iprisk/\(enc)", timeout: 5) {
                    if let res = nc["isResidential"] as? Bool {
                        head.typeLabel = res ? "家宽" : "机房"
                        head.nativeLabel = res ? "原生" : "广播"
                    } else if let ct = nc["company_type"] as? String {
                        head.typeLabel = ["hosting": "机房", "residential": "家宽",
                                          "mobile": "移动", "corporate": "企业"][ct] ?? ""
                    }
                    if let bc = nc["isBroadcast"] as? Bool {
                        head.nativeLabel = bc ? "广播" : "原生"
                    }
                }
            }
            data.mediumHead = head
        }
        // 大号头：只用这一套数据
        if let r = report, let ip = r["ip"] as? String, !ip.isEmpty {
            var head = IPHead()
            head.ip = ip
            if let loc = r["location"] as? [String: Any] {
                head.countryCode = loc["country"] as? String ?? ""
                head.city = loc["city"] as? String ?? ""
            }
            if let asn = num(r["asn"]) { head.asn = "AS\(Int(asn))" }
            head.org = ((r["org"] as? String) ?? "").components(separatedBy: " - ").first ?? ""
            if let health = r["health"] as? [String: Any], let s = num(health["score"]) {
                head.score = Int(s.rounded())
                head.grade = health["grade"] as? String ?? ""
            }
            if let type = r["type"] as? [String: Any], let v = type["verdict"] as? String {
                head.typeLabel = ["hosting": "机房/云", "residential": "家宽", "mobile": "移动",
                                  "corporate": "企业"][v] ?? "未知类型"
            }
            if let nat = r["native"] as? [String: Any], let v = nat["verdict"] as? String {
                head.nativeLabel = ["native": "原生", "broadcast": "广播"][v] ?? "未知"
            }
            if let net = r["network"] as? [String: Any], let h = num(net["humanPct"]) {
                head.humanPct = h
            }
            if let cats = r["categories"] as? [[String: Any]] {
                func hits(_ k: String) -> Int? {
                    for c in cats where (c["key"] as? String) == k {
                        if let h = num(c["hits"]) { return Int(h) }
                    }
                    return nil
                }
                if let a = hits("anon"), let b = hits("bl"), let n = hits("net") {
                    head.riskLine = "风险：匿名 \(a) · 黑名单 \(b) · 网络 \(n)"
                }
            }
            data.largeHead = head
        }
        // 顶层字段供小组件用：优先大号，缺了用中号，不拼字段；风险检测单独取中号头 IP
        if let l = data.largeHead {
            data.ip = l.ip; data.countryCode = l.countryCode; data.city = l.city
            data.asn = l.asn; data.org = l.org
            data.typeLabel = l.typeLabel; data.nativeLabel = l.nativeLabel
            data.score = l.score; data.grade = l.grade
            data.humanPct = l.humanPct; data.riskLine = l.riskLine
        } else if let m = data.mediumHead {
            data.ip = m.ip; data.countryCode = m.countryCode; data.city = m.city
            data.asn = m.asn; data.org = m.org
            data.typeLabel = m.typeLabel; data.nativeLabel = m.nativeLabel
        }
        if data.ip != "—" {
            if data.ip.contains(":") { data.nodeV6 = data.ip } else { data.nodeV4 = data.ip }
        }
        if data.ip == "—" {
            if let ip = exit?["ip"] {
                data.ip = ip
            } else if let ip = fallback {
                data.ip = ip
            }
            if data.ip != "—" {
                if data.ip.contains(":") { data.nodeV6 = data.ip } else { data.nodeV4 = data.ip }
            }
            if data.countryCode.isEmpty, let loc = exit?["loc"] { data.countryCode = loc }
        }
        if let b = backup, (b["ip"] as? String) == data.ip || data.org.isEmpty {
            if data.org.isEmpty, let org = b["org"] as? String, !org.isEmpty {
                data.org = org
                if data.asn.isEmpty, org.hasPrefix("AS"),
                   let sp = org.firstIndex(of: " ") {
                    data.asn = String(org[..<sp])
                }
            }
            if data.countryCode.isEmpty { data.countryCode = b["country"] as? String ?? "" }
            if data.city.isEmpty { data.city = b["city"] as? String ?? "" }
        }
        data.localV4 = locals.0
        data.localV6 = locals.1
        if data.nodeV6 == nil { data.nodeV6 = nodeV6 }
        let exitLoc = exit?["loc"] ?? (data.countryCode.isEmpty ? nil : data.countryCode)
        return (data, fraud, exitLoc)
    }

    static func plainIP(_ url: String, v6: Bool) async -> String? {
        guard let (t, _) = await text(url, timeout: 6) else { return nil }
        let ip = t.trimmingCharacters(in: .whitespacesAndNewlines)
            .components(separatedBy: .whitespaces).first ?? ""
        guard !ip.isEmpty, ip.contains(":") == v6 else { return nil }
        return ip
    }

    static func fallbackIP() async -> String? {
        await withTaskGroup(of: String?.self) { group in
            for url in ["https://api.ipify.org", "https://api.ip.sb/ip", "https://ifconfig.me/ip"] {
                group.addTask { await plainIP(url, v6: false) }
                group.addTask { await plainIP(url, v6: true) }
            }
            group.addTask {
                if let j = await json("https://ipinfo.io/json", timeout: 6),
                   let ip = j["ip"] as? String { return ip }
                return nil
            }
            for await ip in group {
                if let ip = ip {
                    group.cancelAll()
                    return ip
                }
            }
            return nil
        }
    }

    static func localIPs() async -> (String?, String?) {
        async let v4Task: String? = {
            if let j = await json("https://myip.ipip.net/json", timeout: 6),
               let d = j["data"] as? [String: Any], let ip = d["ip"] as? String, !ip.contains(":") {
                return ip
            }
            return nil
        }()
        async let traceTask = trace("https://www.qualcomm.cn/cdn-cgi/trace")
        var v4 = await v4Task
        var v6: String? = nil
        if let tr = await traceTask, let ip = tr["ip"] {
            if ip.contains(":") { v6 = ip } else if v4 == nil { v4 = ip }
        }
        return (v4, v6)
    }

    // MARK: 风险检测

    static func checkRisk(ip: String, fraud: Int?) async -> [RiskItem] {
        let enc = ip.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? ip
        let ncTask = Task { await json("https://ip.net.coffee/api/iprisk/\(enc)", timeout: 6) }

        async let ippure: RiskItem = {
            if let f = fraud { return .graded("IPPure", f) }
            if let j = await json("https://my.ippure.com/v1/info", timeout: 6),
               let f = num(j["fraudScore"]) { return .graded("IPPure", Int(f.rounded())) }
            return .undetected("IPPure")
        }()
        async let ipapi: RiskItem = {
            var ab = (await ncTask.value)?["abuser_score"] as? String
            if ab == nil {
                let q = ip.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ip
                if let j = await json("https://api.ipapi.is/?q=\(q)", timeout: 6),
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
            if let j = await json("https://proxycheck.io/v2/\(enc)?vpn=1&risk=1", timeout: 6),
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
            if let nc = await ncTask.value { return verdict(nc) }
            return .undetected("IPRegistry")
        }()
        async let netcoffee: RiskItem = {
            guard let nc = await ncTask.value else { return .undetected("Net.Coffee") }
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
            if let j = await json("https://ip.xbuding.com/api/ip/\(enc)", timeout: 6),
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

    // 按钮页额外两家：与八家并行抓，单家超时只灰自己，不阻塞其他；
    // 抓不到 text 留空，按钮只显示灰色名称
    static func checkExtraRisks(ip: String) async -> [RiskItem] {
        async let toushi: RiskItem = {
            // 只能测当前出口，查指定 IP 要过人机验证
            if let j = await json("https://www.iptoushi.com/api/check?fast=1", timeout: 6),
               let risk = j["risk"] as? [String: Any], let s = num(risk["score"]) {
                return .graded("IP透视", min(100, max(0, Int(s.rounded()))))
            }
            return RiskItem(name: "IP透视", text: "", level: 4)
        }()
        async let ipx: RiskItem = {
            // 查中号头 IP；分数是纯净度越高越好，颜色按 100-纯净分走风险分档
            guard ip != "—", !ip.isEmpty else {
                return RiskItem(name: "IPX", text: "", level: 4)
            }
            let enc = ip.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? ip
            if let j = await json("https://ipx.al/api/report/\(enc)", timeout: 7),
               let health = j["health"] as? [String: Any], let s = num(health["score"]) {
                let purity = min(100, max(0, Int(s.rounded())))
                let risk = 100 - purity
                let word = risk >= 80 ? "极高" : risk >= 70 ? "高危" : risk >= 40 ? "中等" : "低危"
                let level = risk >= 80 ? 3 : risk >= 70 ? 2 : risk >= 40 ? 1 : 0
                return RiskItem(name: "IPX", text: "\(word)纯净 (\(purity))", level: level)
            }
            return RiskItem(name: "IPX", text: "", level: 4)
        }()
        return await [toushi, ipx]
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
            // 与原大号组件一致：403/验证码先当 bot，再用 favicon 兜底判可用，
            // 不能一见 403 就判红（实际能连上时常是机器人拦截）
            var status: String? = nil
            if let (t, code) = await text("https://www.meta.ai/", timeout: 10) {
                if code == 200 {
                    if t.range(of: "not available in your (region|country)", options: [.regularExpression, .caseInsensitive]) != nil {
                        status = "blocked"
                    } else if t.contains("Meta AI") || t.contains("meta.ai") {
                        status = "ok"
                    } else if t.range(of: "verify you are human|captcha|unusual traffic|are you a robot|just a moment|checking your browser",
                                      options: [.regularExpression, .caseInsensitive]) != nil {
                        status = "bot"
                    } else { status = "unknown" }
                } else if code == 403 || code == 429 {
                    status = t.range(of: "not available in your (region|country)",
                                     options: [.regularExpression, .caseInsensitive]) != nil ? "blocked" : "bot"
                }
            }
            if status == "ok" { return ServiceItem(name: s.name, status: "ok") }
            if status == "blocked" { return ServiceItem(name: s.name, status: "blocked") }
            for fav in ["https://www.meta.ai/favicon.ico", "https://muse.ai/favicon.ico"] {
                if let (_, code) = await request(fav, timeout: 6), code == 200 {
                    return ServiceItem(name: s.name, status: "ok")
                }
            }
            if status == "bot" { return ServiceItem(name: s.name, status: "blocked") }
            return ServiceItem(name: s.name, status: status ?? "unreachable")
        }
        if s.url == "gemini" {
            let rpcs = [
                ("FdrFJe", "f.req=[[[\"FdrFJe\",\"[\\\"root\\\"]\",null,\"generic\"]]]"),
                ("K4WWud", "f.req=[[[\"K4WWud\",\"[[0],[\\\"en-US\\\"]]\",null,\"generic\"]]]"),
            ]
            for (name, body) in rpcs {
                if let (data, code) = await request(
                    "https://gemini.google.com/_/BardChatUi/data/batchexecute", timeout: 5,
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
            if let (t, code) = await text("https://gemini.google.com/app", timeout: 6) {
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
            if let j = await json("https://ipinfo.io/json", timeout: 6),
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
                    async let reach = request(s.fav + "?_=\(Int.random(in: 0...999999))", timeout: 6)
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

    // 流量头常挂在 302 重定向响应上，跟随跳转后就看不到了，跳转时先记下来
    final class RedirectCapture: NSObject, URLSessionTaskDelegate {
        var userInfoHeader: String?
        func urlSession(_ session: URLSession, task: URLSessionTask,
                        willPerformHTTPRedirection response: HTTPURLResponse,
                        newRequest request: URLRequest,
                        completionHandler: @escaping (URLRequest?) -> Void) {
            if let header = response.value(forHTTPHeaderField: "subscription-userinfo") {
                userInfoHeader = header
            }
            completionHandler(request)
        }
    }

    static func subInfo(config: SubConfig) async -> SubInfo {
        let name = config.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "订阅" : config.name.trimmingCharacters(in: .whitespacesAndNewlines)
        var info = SubInfo(name: name)
        info.resetDay = Int(config.resetDay) ?? 0
        let url = config.url.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "%20")
        guard !url.isEmpty, let u = URL(string: url), u.scheme != nil else {
            info.error = "订阅链接格式不对，检查是否粘贴完整"
            return info
        }
        let cached = Store.loadSubInfo(url: url)
        let uas = ["clash.meta/v1.18.10", "ClashforWindows/0.20.39", "clash-verge/v2.2.3",
                   "mihomo/1.18.10", "v2rayN/6.42", "Surge/5.0",
                   "Quantumult X/1.5.0", "Shadowrocket/2070", "sing-box/1.11.0"]
        var bestNodes = cached?.nodeCount ?? 0
        var lastError: String?
        var attempts = 0
        let deadline = Date().addingTimeInterval(14)
        for ua in uas {
            if Task.isCancelled { break }
            // 用量拿到但到期还没拿到时继续换 UA 补到期，不能提前停
            // （有的 UA 只回用量不回 expire，小组件恰好拿到带 expire 的那份就会出现 App 看不到到期）
            let expireKnown = info.expire > 0 || info.expireIsLongTerm
            if info.ok && expireKnown && (bestNodes > 0 || attempts >= 3) { break }
            if info.ok && attempts >= 6 { break }
            let remaining = deadline.timeIntervalSinceNow
            if remaining <= 0.5 { break }
            attempts += 1
            var req = URLRequest(url: u, timeoutInterval: min(6, remaining))
            req.setValue(ua, forHTTPHeaderField: "User-Agent")
            req.cachePolicy = .reloadIgnoringLocalCacheData
            let capture = RedirectCapture()
            do {
                let (data, resp) = try await activeSession.data(for: req, delegate: capture)
                guard let http = resp as? HTTPURLResponse else { continue }
                let body = String(data: data, encoding: .utf8) ?? ""
                bestNodes = max(bestNodes, countNodes(body))
                let header = http.value(forHTTPHeaderField: "subscription-userinfo")
                    ?? capture.userInfoHeader
                let bodyHeader = body.range(of: "subscription-userinfo[:=]\\s*([^\\r\\n]+)",
                                            options: [.regularExpression, .caseInsensitive])
                    .map { String(body[$0]) }
                if info.ok && info.expire <= 0 && !info.expireIsLongTerm {
                    // 已有用量只补到期：后续 UA 的头/正文里有 expire 就合并进来
                    var extra = SubInfo(name: name)
                    if let header = header ?? bodyHeader {
                        _ = parseSubHeader(header, into: &extra)
                    }
                    if extra.expire <= 0 && !extra.expireIsLongTerm {
                        _ = parseSubBody(body, into: &extra,
                                         fallbackTotalGB: Double(config.totalGB) ?? 0)
                    }
                    if extra.expire > 0 || extra.expireIsLongTerm {
                        info.expire = extra.expire
                        info.expireIsLongTerm = extra.expireIsLongTerm
                    }
                } else if !info.ok {
                    if let header = header ?? bodyHeader, parseSubHeader(header, into: &info) {
                        // 已拿到用量；头里没到期时再从正文补
                        if info.expire <= 0 && !info.expireIsLongTerm {
                            var extra = SubInfo(name: name)
                            if parseSubBody(body, into: &extra,
                                            fallbackTotalGB: Double(config.totalGB) ?? 0),
                               extra.expire > 0 || extra.expireIsLongTerm {
                                info.expire = extra.expire
                                info.expireIsLongTerm = extra.expireIsLongTerm
                            }
                        }
                    } else if parseSubBody(body, into: &info,
                                            fallbackTotalGB: Double(config.totalGB) ?? 0) {
                        // 正文里解析到用量
                    } else if let denied = deniedMessage(status: http.statusCode, body: body) {
                        // 拒绝原因最具体，保留不被后续 UA 的超时覆盖
                        if lastError == nil || !lastError!.contains("机场拒绝") { lastError = denied }
                    } else if lastError == nil {
                        lastError = "机场没返回流量信息（HTTP \(http.statusCode)），链接可能失效或需在机场后台开启流量显示"
                    }
                }
            } catch let error as URLError {
                if lastError == nil || !lastError!.contains("机场拒绝") {
                    lastError = networkMessage(error)
                }
            } catch {
                lastError = "请求失败：\(error.localizedDescription)"
            }
        }
        info.nodeCount = bestNodes
        // 本次没拿到到期但缓存里有已知到期，保留缓存到期不被空值覆盖
        if info.expire <= 0 && !info.expireIsLongTerm,
           let cached = cached, cached.expire > 0 || cached.expireIsLongTerm {
            info.expire = cached.expire
            info.expireIsLongTerm = cached.expireIsLongTerm
        }
        if info.ok {
            if info.total <= 0, let gb = Double(config.totalGB), gb > 0 {
                info.total = Int64(gb * 1073741824)
            }
            var (today, series) = Store.recordSubUsage(url: url, remaining: info.remaining)
            // 小组件进程与 App 的用量快照可能对不上（小组件自刷新时今日会算成 0），
            // 同一天的缓存今日/历史只增不减，合并取较大值，与 App 显示一致
            if let cached = cached, cached.ok,
               Calendar.current.isDateInToday(cached.updatedAt) {
                today = max(today, cached.todayUsed)
                if cached.history.count == 7, series.count == 7 {
                    series = zip(series, cached.history).map { max($0, $1) }
                }
                if series.count == 7 { series[6] = max(series[6], today) }
            }
            info.todayUsed = today
            info.history = series
            info.updatedAt = Date()
            info.error = nil
            Store.saveSubInfo(info, url: url)
            return info
        }
        if var cached = cached, cached.ok {
            cached.name = name
            cached.resetDay = info.resetDay
            cached.nodeCount = max(cached.nodeCount, bestNodes)
            cached.stale = true
            cached.error = lastError
            return cached
        }
        info.error = lastError ?? "未获取到流量"
        return info
    }

    static func deniedMessage(status: Int, body: String) -> String? {
        let trustPattern = "IP\\s*未授权|信任\\s*IP"
        if body.range(of: trustPattern, options: .regularExpression) != nil {
            var ipText = ""
            if let re = try? NSRegularExpression(
                pattern: "当前\\s*IP[：:]\\s*(?:<[^>]+>\\s*)*([0-9a-fA-F.:]+)"),
               let m = re.firstMatch(in: body, range: NSRange(body.startIndex..., in: body)),
               let r = Range(m.range(at: 1), in: body) {
                ipText = " \(body[r])"
            }
            return "机场拒绝：当前 IP\(ipText) 未授权，去机场后台添加信任 IP，或换直连/其他节点再刷新"
        }
        if status >= 400 || body.contains("访问被拒绝") {
            return "机场拒绝访问（HTTP \(status)），检查链接是否失效，或当前节点 IP 被拦，换个节点再刷新"
        }
        return nil
    }

    static func networkMessage(_ error: URLError) -> String {
        switch error.code {
        case .timedOut: return "请求超时，当前节点到机场不通，换个节点再刷新"
        case .notConnectedToInternet, .networkConnectionLost: return "网络不通，检查 Loon 是否开启"
        case .cannotFindHost, .dnsLookupFailed: return "域名解析失败，检查链接或 DNS"
        case .secureConnectionFailed, .serverCertificateUntrusted,
             .serverCertificateHasBadDate, .serverCertificateHasUnknownRoot:
            return "证书校验失败，检查链接是否为 https 且未过期"
        default: return "请求失败（\(error.code.rawValue)），换个节点再刷新"
        }
    }

    static func parseSubHeader(_ header: String, into info: inout SubInfo) -> Bool {
        var up: Int64 = 0, down: Int64 = 0, total: Int64 = 0, expire: Int64 = 0
        var expireIsLongTerm = false
        var found = false
        for part in header.split(separator: ";") {
            let kv = part.split(separator: "=", maxSplits: 1)
                .map { $0.trimmingCharacters(in: .whitespaces) }
            guard kv.count == 2 else { continue }
            let key = kv[0].lowercased()
            if ["expire", "expiry", "expires", "expire_time", "expiration", "expire_at", "expired_at", "expiry_time", "expiration_time", "end_time", "valid_until"].contains(key) {
                // expire 可能是秒/毫秒时间戳，也可能是日期字符串；解析不到保持 0 显示「到期 --」，不误报长期
                if let number = Double(kv[1]) {
                    if number > 0 {
                        expire = Int64(number)
                        expireIsLongTerm = false
                    } else {
                        // 头里明确写 expire=0 是长期有效（Egern 口径），与缺失区分
                        expire = 0
                        expireIsLongTerm = true
                    }
                } else if ["长期", "永久", "不限", "never", "permanent", "unlimited"].contains(where: { kv[1].lowercased().contains($0) }) {
                    expire = 0
                    expireIsLongTerm = true
                } else if let re = try? NSRegularExpression(pattern: "([12]\\d{3})[-/.](\\d{1,2})[-/.](\\d{1,2})"),
                          let m = re.firstMatch(in: kv[1], range: NSRange(kv[1].startIndex..., in: kv[1])),
                          let ry = Range(m.range(at: 1), in: kv[1]),
                          let rm = Range(m.range(at: 2), in: kv[1]),
                          let rd = Range(m.range(at: 3), in: kv[1]),
                          let date = Calendar.current.date(from: DateComponents(
                              year: Int(kv[1][ry]), month: Int(kv[1][rm]), day: Int(kv[1][rd]))) {
                    expire = Int64(date.timeIntervalSince1970)
                    expireIsLongTerm = false
                }
                continue
            }
            guard let number = Double(kv[1]) else { continue }
            let v = Int64(number)
            switch key {
            case "upload": up = v; found = true
            case "download": down = v; found = true
            case "total": total = v; found = true
            default: break
            }
        }
        guard found else { return false }
        info.used = up + down
        info.total = total
        info.expire = expire > 1000000000000 ? expire / 1000 : expire
        info.expireIsLongTerm = expireIsLongTerm && info.expire <= 0
        info.ok = true
        return true
    }

    static func parseSubBody(_ body: String, into info: inout SubInfo,
                             fallbackTotalGB: Double = 0) -> Bool {
        func bytes(_ pattern: String) -> Int64? {
            guard let re = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
                  let m = re.firstMatch(in: body, range: NSRange(body.startIndex..., in: body)),
                  let r1 = Range(m.range(at: 1), in: body),
                  let r2 = Range(m.range(at: 2), in: body),
                  let v = Double(body[r1]) else { return nil }
            let powers = ["B": 0, "KB": 1, "MB": 2, "GB": 3, "TB": 4, "PB": 5]
            guard let p = powers[String(body[r2]).uppercased()] else { return nil }
            return Int64(v * pow(1024, Double(p)))
        }
        guard let remaining = bytes("剩余(?:流量)?[：:\\s]*([0-9]+(?:\\.[0-9]+)?)\\s*(PB|TB|GB|MB|KB|B)")
        else { return false }
        let total = bytes("(?:总(?:流量|量)|套餐流量)[：:\\s]*([0-9]+(?:\\.[0-9]+)?)\\s*(PB|TB|GB|MB|KB|B)")
        let used = bytes("已用(?:流量)?[：:\\s]*([0-9]+(?:\\.[0-9]+)?)\\s*(PB|TB|GB|MB|KB|B)")
        // 正文只有剩余时按设置的总量估算，没填按 100 GB
        let fallback = Int64((fallbackTotalGB > 0 ? fallbackTotalGB : 100) * 1073741824)
        info.total = total ?? max(fallback, remaining)
        info.used = used ?? max(0, info.total - remaining)
        if let re = try? NSRegularExpression(
            pattern: "(?:有效期|到期(?:时间)?|过期(?:时间)?)[：:\\s]*([12]\\d{3})[-/.](\\d{1,2})[-/.](\\d{1,2})"),
           let m = re.firstMatch(in: body, range: NSRange(body.startIndex..., in: body)),
           let ry = Range(m.range(at: 1), in: body),
           let rm = Range(m.range(at: 2), in: body),
           let rd = Range(m.range(at: 3), in: body),
           let date = Calendar.current.date(from: DateComponents(
               year: Int(body[ry]), month: Int(body[rm]), day: Int(body[rd]))) {
            info.expire = Int64(date.timeIntervalSince1970)
            info.expireIsLongTerm = false
        } else if ["长期有效", "永久有效", "永不过期", "不限时"].contains(where: { body.contains($0) }) {
            info.expire = 0
            info.expireIsLongTerm = true
        }
        info.ok = true
        return true
    }

    static func countNodes(_ body: String) -> Int {
        if body.isEmpty { return 0 }
        let protocols = ["vmess://", "vless://", "trojan://", "hysteria2://", "hysteria://",
                         "hy2://", "tuic://", "ssr://", "ss://", "snell://", "anytls://",
                         "wireguard://", "wg://"]
        func countLinks(_ text: String) -> Int {
            protocols.reduce(0) { $0 + text.components(separatedBy: $1).count - 1 }
        }
        let direct = countLinks(body)
        if direct > 0 { return direct }
        if let range = body.range(of: "proxies:") {
            let section = String(body[range.upperBound...])
            let names = section.components(separatedBy: "- name:").count - 1
                + section.components(separatedBy: "- {name:").count - 1
            if names > 0 { return names }
        }
        if let re = try? NSRegularExpression(
            pattern: "^\\s*[^#;\\n=]+?=\\s*(ss|ssr|vmess|vless|trojan|snell|tuic|hysteria2?|wireguard|anytls|socks5(-tls)?|https?)\\s*,",
            options: [.caseInsensitive, .anchorsMatchLines]) {
            let n = re.numberOfMatches(in: body, range: NSRange(body.startIndex..., in: body))
            if n > 0 { return n }
        }
        let trimmed = body.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.count > 20,
           let data = Data(base64Encoded: trimmed, options: [.ignoreUnknownCharacters]),
           let decoded = String(data: data, encoding: .utf8) {
            return countLinks(decoded)
        }
        return 0
    }
}
