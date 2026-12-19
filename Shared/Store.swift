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
        if merged.contains(where: {
            !$0.url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }) {
            return merged
        }
        // JSON 读不到时用纯文本备份键兜底（保存时同步写 subURL1...4 / subName1...4）
        var migrated: [SubConfig] = []
        for i in 1...4 {
            let url = UserDefaults.standard.string(forKey: "subURL\(i)")
                ?? defaults.string(forKey: "subURL\(i)") ?? ""
            if !url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                let name = UserDefaults.standard.string(forKey: "subName\(i)") ?? ""
                while migrated.count < i - 1 { migrated.append(SubConfig()) }
                migrated.append(SubConfig(name: name.isEmpty ? "订阅 \(i)" : name, url: url))
            }
        }
        return migrated.isEmpty ? merged : migrated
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
        defaults.synchronize()
        UserDefaults.standard.synchronize()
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
        for store in [defaults, UserDefaults.standard] {
            if let raw = store.data(forKey: subKey(url) + ".info"),
               let info = try? JSONDecoder().decode(SubInfo.self, from: raw) {
                return info
            }
        }
        return nil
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
