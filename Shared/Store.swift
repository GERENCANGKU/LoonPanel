import Foundation
import Security

enum Store {
    // 钥匙串备份：删 App 重装（同证书签名）后链接还能找回，不随本机存储一起丢
    static func keychainSave(_ data: Data) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "com.gerencangku.LoonPanel",
            kSecAttrAccount as String: "subConfigs",
        ]
        SecItemDelete(query as CFDictionary)
        var add = query
        add[kSecValueData as String] = data
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        SecItemAdd(add as CFDictionary, nil)
    }
    static func keychainLoad() -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "com.gerencangku.LoonPanel",
            kSecAttrAccount as String: "subConfigs",
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess else { return nil }
        return item as? Data
    }
    static let groupID = "group.com.gerencangku.loonpanel"
    static var defaults: UserDefaults {
        UserDefaults(suiteName: groupID) ?? .standard
    }
    // 企业签重签可能剥离 App Group 权限：容器拿不到就是没共享通道，
    // suite defaults 会变成各自独立的一份，App 写的快照小组件读不到
    static var groupContainerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupID)
    }
    static var groupAvailable: Bool { groupContainerURL != nil }
    // 把已保存配置镜像到 App Group（JSON + 纯文本键），
    // App 启动/回前台/加载后都调，不依赖用户重新保存
    static func mirrorSubConfigsToGroup() {
        let list = loadSubConfigs()
        guard list.contains(where: {
            !$0.url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }) else { return }
        if let raw = try? JSONEncoder().encode(list) {
            defaults.set(raw, forKey: "subConfigs")
        }
        for i in 0..<4 {
            let cfg = i < list.count ? list[i] : SubConfig()
            defaults.set(cfg.url, forKey: "subURL\(i + 1)")
            defaults.set(cfg.name, forKey: "subName\(i + 1)")
        }
        defaults.synchronize()
    }
    // 用配置+缓存拼快照写给小组件（显示缓存时也写，不等刷新完成）
    static func syncSubWidgetSnapshotFromCache() {
        mirrorSubConfigsToGroup()
        let snapshot = loadSubConfigs().filter {
            !$0.url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }.map { cfg -> SubInfo in
            if let cached = loadSubInfo(
                url: cfg.url.trimmingCharacters(in: .whitespacesAndNewlines)) {
                return cached
            }
            var placeholder = SubInfo(name: cfg.name.isEmpty ? "订阅" : cfg.name)
            placeholder.loading = true
            return placeholder
        }
        if !snapshot.isEmpty { saveSubWidgetSnapshot(snapshot) }
    }
    // 空状态诊断（不含链接）：快照条数/配置条数/共享容器是否可用
    static func subWidgetDiagnostics() -> String {
        let snap = loadSubWidgetSnapshot().count
        let cfg = loadSubConfigs().filter {
            !$0.url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }.count
        return "诊断：快照 \(snap) · 配置 \(cfg) · 共享容器 \(groupAvailable ? "可用" : "不可用")"
    }
    static func save(_ data: PanelData) {
        if let raw = try? JSONEncoder().encode(data) {
            defaults.set(raw, forKey: "panelData")
            defaults.synchronize()
        }
    }
    static func load() -> PanelData? {
        guard let raw = defaults.data(forKey: "panelData") else { return nil }
        return try? JSONDecoder().decode(PanelData.self, from: raw)
    }
    static var maskIP: Bool {
        get { defaults.object(forKey: "maskIP") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "maskIP") }
    }

    static func loadSubConfigs() -> [SubConfig] {
        // App Group 与本机各存一份，逐项合并取非空字段，任一处被清空也不丢链接
        var merged: [SubConfig] = []
        var raws: [Data] = []
        if let raw = defaults.data(forKey: "subConfigs") { raws.append(raw) }
        if let raw = UserDefaults.standard.data(forKey: "subConfigs") { raws.append(raw) }
        if let raw = keychainLoad() { raws.append(raw) }
        for raw in raws {
            guard let list = try? JSONDecoder().decode([SubConfig].self, from: raw) else { continue }
            for (i, cfg) in list.enumerated() {
                while merged.count <= i { merged.append(SubConfig()) }
                if merged[i].name.isEmpty { merged[i].name = cfg.name }
                if merged[i].url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    merged[i].url = cfg.url
                }
                if merged[i].resetDay.isEmpty { merged[i].resetDay = cfg.resetDay }
                if merged[i].totalGB.isEmpty { merged[i].totalGB = cfg.totalGB }
            }
        }
        // 纯文本备份键逐项合并（保存时同步写 subURL1...4 / subName1...4）：
        // JSON 某份是旧的（比如只有 3 个）时，第 4 个靠纯文本键补回来；
        // 小组件里 standard 是它自己的容器，必须先读 App Group 那份，空串当没有
        for i in 1...4 {
            let url = [defaults.string(forKey: "subURL\(i)"),
                       UserDefaults.standard.string(forKey: "subURL\(i)")]
                .compactMap { $0 }
                .first { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty } ?? ""
            guard !url.isEmpty else { continue }
            while merged.count < i { merged.append(SubConfig()) }
            if merged[i - 1].url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                merged[i - 1].url = url
            }
            if merged[i - 1].name.isEmpty {
                let name = [defaults.string(forKey: "subName\(i)"),
                            UserDefaults.standard.string(forKey: "subName\(i)")]
                    .compactMap { $0 }.first { !$0.isEmpty } ?? ""
                if !name.isEmpty { merged[i - 1].name = name }
            }
        }
        return merged
    }
    static func saveSubConfigs(_ list: [SubConfig]) {
        // 全空列表不覆盖已保存的链接，防止页面状态未同步时误清
        let hasURL = list.contains {
            !$0.url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        if !hasURL {
            let existing = loadSubConfigs()
            if existing.contains(where: {
                !$0.url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            }) { return }
        }
        if let raw = try? JSONEncoder().encode(list) {
            defaults.set(raw, forKey: "subConfigs")
            UserDefaults.standard.set(raw, forKey: "subConfigs")
            keychainSave(raw)
        }
        // 纯文本备份键，JSON 出问题时还能恢复链接
        for i in 0..<4 {
            let cfg = i < list.count ? list[i] : SubConfig()
            for store in [defaults, UserDefaults.standard] {
                store.set(cfg.url, forKey: "subURL\(i + 1)")
                store.set(cfg.name, forKey: "subName\(i + 1)")
            }
        }
        // 同步写小组件快照：有缓存用缓存，没缓存放占位卡，
        // 小组件读快照就能显示，不依赖它自己读配置成功
        let snapshot = list.filter {
            !$0.url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }.map { cfg -> SubInfo in
            if let cached = loadSubInfo(
                url: cfg.url.trimmingCharacters(in: .whitespacesAndNewlines)) {
                return cached
            }
            var placeholder = SubInfo(name: cfg.name.isEmpty ? "订阅" : cfg.name)
            placeholder.loading = true
            return placeholder
        }
        if !snapshot.isEmpty { saveSubWidgetSnapshot(snapshot) }
        defaults.synchronize()
        UserDefaults.standard.synchronize()
    }
    // App 写给中号订阅小组件的快照（App Group），小组件优先读它
    static func saveSubWidgetSnapshot(_ subs: [SubInfo]) {
        guard !subs.isEmpty, let raw = try? JSONEncoder().encode(Array(subs.prefix(4))) else { return }
        defaults.set(raw, forKey: "subWidgetSubs")
        defaults.synchronize()
        // 降级通道：共享容器文件再存一份，defaults 某份被清时还能读
        if let dir = groupContainerURL {
            try? raw.write(to: dir.appendingPathComponent("subWidgetSubs.json"),
                           options: .atomic)
        }
    }
    static func loadSubWidgetSnapshot() -> [SubInfo] {
        if let raw = defaults.data(forKey: "subWidgetSubs"),
           let list = try? JSONDecoder().decode([SubInfo].self, from: raw),
           !list.isEmpty { return list }
        if let dir = groupContainerURL,
           let raw = try? Data(contentsOf: dir.appendingPathComponent("subWidgetSubs.json")),
           let list = try? JSONDecoder().decode([SubInfo].self, from: raw) {
            return list
        }
        return []
    }
    static func subKey(_ url: String) -> String {
        var hash: UInt64 = 5381
        for b in url.utf8 { hash = ((hash << 5) &+ hash) ^ UInt64(b) }
        return "sub.\(String(hash, radix: 36))"
    }
    static func saveSubInfo(_ info: SubInfo, url: String) {
        if let raw = try? JSONEncoder().encode(info) {
            defaults.set(raw, forKey: subKey(url) + ".info")
            UserDefaults.standard.set(raw, forKey: subKey(url) + ".info")
        }
    }
    static func loadSubInfo(url: String) -> SubInfo? {
        // App Group 与本机两份都读：同一天取今日用量较大的那份
        // （小组件自刷新可能写入今日 0 的版本，不能盖掉 App 的真实今日/历史），
        // 不同天取更新的那份
        var candidates: [SubInfo] = []
        for store in [defaults, UserDefaults.standard] {
            if let raw = store.data(forKey: subKey(url) + ".info"),
               let info = try? JSONDecoder().decode(SubInfo.self, from: raw) {
                candidates.append(info)
            }
        }
        guard candidates.count > 1 else { return candidates.first }
        let cal = Calendar.current
        return candidates.max { a, b in
            // 已知到期的那份优先，旧缓存 expire 为空不能盖掉带到期的新缓存
            let aExpire = a.expire > 0 || a.expireIsLongTerm
            let bExpire = b.expire > 0 || b.expireIsLongTerm
            if aExpire != bExpire { return bExpire }
            if cal.isDate(a.updatedAt, inSameDayAs: b.updatedAt) {
                if a.todayUsed != b.todayUsed { return a.todayUsed < b.todayUsed }
                return a.updatedAt < b.updatedAt
            }
            return a.updatedAt < b.updatedAt
        }
    }
    static func recordSubUsage(url: String, remaining: Int64) -> (Int64, [Int64]) {
        let cal = Calendar.current
        func dayKey(_ date: Date) -> String {
            let c = cal.dateComponents([.year, .month, .day], from: date)
            return "\(c.year ?? 0)-\(c.month ?? 0)-\(c.day ?? 0)"
        }
        let today = dayKey(Date())
        let snapKey = subKey(url) + ".day"
        let histKey = subKey(url) + ".hist"
        var snapDate = defaults.string(forKey: snapKey + ".date") ?? ""
        var snapStart = Int64(defaults.integer(forKey: snapKey + ".start"))
        if snapDate != today || remaining > snapStart + 1048576 {
            snapDate = today
            snapStart = remaining
            defaults.set(snapDate, forKey: snapKey + ".date")
            defaults.set(Int(snapStart), forKey: snapKey + ".start")
        }
        let usedToday = max(0, snapStart - remaining)
        var hist = defaults.dictionary(forKey: histKey) as? [String: Int] ?? [:]
        hist[today] = Int(usedToday)
        var keep: [String: Int] = [:]
        var series: [Int64] = []
        for i in stride(from: 6, through: 0, by: -1) {
            let d = dayKey(Date().addingTimeInterval(-Double(i) * 86400))
            if let v = hist[d] { keep[d] = v; series.append(Int64(v)) } else { series.append(-1) }
        }
        defaults.set(keep, forKey: histKey)
        return (usedToday, series)
    }
}
