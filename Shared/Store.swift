import Foundation

enum Store {
    static let groupID = "group.com.gerencangku.loonpanel"
    static var defaults: UserDefaults {
        UserDefaults(suiteName: groupID) ?? .standard
    }
    static func save(_ data: PanelData) {
        if let raw = try? JSONEncoder().encode(data) {
            defaults.set(raw, forKey: "panelData")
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
        // App Group 与本机各存一份，签名后分组不可用时链接也不丢
        var candidates: [[SubConfig]] = []
        for store in [defaults, UserDefaults.standard] {
            if let raw = store.data(forKey: "subConfigs"),
               let list = try? JSONDecoder().decode([SubConfig].self, from: raw), !list.isEmpty {
                candidates.append(list)
            }
        }
        if let withURL = candidates.first(where: {
            $0.contains { !$0.url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        }) {
            return withURL
        }
        if let first = candidates.first { return first }
        var migrated: [SubConfig] = []
        for i in 1...2 {
            if let url = UserDefaults.standard.string(forKey: "subURL\(i)"), !url.isEmpty {
                migrated.append(SubConfig(name: "订阅 \(i)", url: url))
            }
        }
        return migrated
    }
    static func saveSubConfigs(_ list: [SubConfig]) {
        if let raw = try? JSONEncoder().encode(list) {
            defaults.set(raw, forKey: "subConfigs")
            UserDefaults.standard.set(raw, forKey: "subConfigs")
        }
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
