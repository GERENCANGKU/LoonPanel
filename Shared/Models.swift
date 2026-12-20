import Foundation
import SwiftUI

struct RiskItem: Codable, Identifiable {
    var name: String
    var text: String
    var level: Int
    var id: String { name }
    var color: Color {
        switch level {
        case 0: return Color(red: 0.20, green: 0.78, blue: 0.35)
        case 1: return Color(red: 1.0, green: 0.58, blue: 0.0)
        case 2: return Color(red: 1.0, green: 0.42, blue: 0.0)
        case 3: return Color(red: 1.0, green: 0.23, blue: 0.19)
        default: return Color.gray
        }
    }
    // 统一成 0-100 风险系数，供角标取八家最严重分数。
    // Net.Coffee 显示的是信任分，换算为 100-信任分；无数字的标签按等级估算。
    var riskScore: Int? {
        guard level < 4 else { return nil }
        let number = text
            .components(separatedBy: CharacterSet(charactersIn: "0123456789.").inverted)
            .compactMap(Double.init)
            .first
        if let number {
            // Net.Coffee 显示信任分、IPX 显示纯净分，都是越高越好，换算成风险分
            let score = (name == "Net.Coffee" || name == "IPX") ? 100 - number : number
            return min(100, max(0, Int(score.rounded())))
        }
        return [0, 50, 80, 95][min(3, max(0, level))]
    }
    static func undetected(_ name: String) -> RiskItem { RiskItem(name: name, text: "未检测", level: 4) }
    static var placeholders: [RiskItem] {
        ["ProxyCheck", "IPPure", "IPApi", "XBuding",
         "HProxy", "IPRegistry", "Net.Coffee", "IPFinal"].map { undetected($0) }
    }
    // 按钮页额外两家带分数，抓不到只显示灰色名称；不进首页八家和角标
    static var extraPlaceholders: [RiskItem] {
        ["IP透视", "IPX"].map { RiskItem(name: $0, text: "", level: 4) }
    }
    static func graded(_ name: String, _ risk: Int) -> RiskItem {
        if risk >= 80 { return RiskItem(name: name, text: "极高 (\(risk))", level: 3) }
        if risk >= 70 { return RiskItem(name: name, text: "高危 (\(risk))", level: 2) }
        if risk >= 40 { return RiskItem(name: name, text: "中等 (\(risk))", level: 1) }
        return RiskItem(name: name, text: "低危 (\(risk))", level: 0)
    }
}

struct ServiceItem: Codable, Identifiable {
    var name: String
    var status: String
    var id: String { name }
    var ok: Bool { status == "ok" || status == "inferred-ok" }
    var color: Color {
        if status == "ok" { return Color(red: 0.20, green: 0.78, blue: 0.35) }
        if status == "inferred-ok" || status == "unknown" { return Color(red: 1.0, green: 0.58, blue: 0.0) }
        return Color(red: 1.0, green: 0.23, blue: 0.19)
    }
}

struct IPHead: Codable {
    var ip: String = "—"
    var countryCode: String = ""
    var city: String = ""
    var asn: String = ""
    var org: String = ""
    var typeLabel: String = ""
    var nativeLabel: String = ""
    var score: Int? = nil
    var grade: String = ""
    var humanPct: Double? = nil
    var riskLine: String = ""
    var place: String {
        let name = CountryName.of(countryCode)
        return city.isEmpty ? name : "\(name) · \(city)"
    }
    var flag: String {
        guard countryCode.count == 2 else { return "" }
        var s = ""
        for c in countryCode.uppercased().unicodeScalars {
            if let scalar = UnicodeScalar(0x1F1E6 + c.value - 65) { s.unicodeScalars.append(scalar) }
        }
        return s
    }
}

struct PanelData: Codable {
    var mediumHead: IPHead? = nil
    var largeHead: IPHead? = nil
    var ip: String = "—"
    var countryCode: String = ""
    var city: String = ""
    var asn: String = ""
    var org: String = ""
    var typeLabel: String = ""
    var nativeLabel: String = ""
    var score: Int? = nil
    var grade: String = ""
    var humanPct: Double? = nil
    var riskLine: String = ""
    var localV4: String? = nil
    var localV6: String? = nil
    var nodeV4: String? = nil
    var nodeV6: String? = nil
    var risks: [RiskItem] = RiskItem.placeholders
    var extraRisks: [RiskItem] = RiskItem.extraPlaceholders
    var ai: [ServiceItem] = []
    var stream: [ServiceItem] = []
    var updatedAt: Date = Date()

    var place: String {
        let name = CountryName.of(countryCode)
        return city.isEmpty ? name : "\(name) · \(city)"
    }
    var flag: String {
        guard countryCode.count == 2 else { return "" }
        var s = ""
        for c in countryCode.uppercased().unicodeScalars {
            if let scalar = UnicodeScalar(0x1F1E6 + c.value - 65) { s.unicodeScalars.append(scalar) }
        }
        return s
    }
    enum CodingKeys: String, CodingKey {
        case mediumHead, largeHead, ip, countryCode, city, asn, org, typeLabel
        case nativeLabel, score, grade, humanPct, riskLine, localV4, localV6
        case nodeV4, nodeV6, risks, extraRisks, ai, stream, updatedAt
    }
    var aiOk: Int { ai.filter { $0.ok }.count }
    var streamOk: Int { stream.filter { $0.status == "ok" }.count }
    var updateText: String {
        let f = DateFormatter()
        f.dateFormat = "MM-dd HH:mm"
        return f.string(from: updatedAt)
    }
}

// 旧缓存缺新字段（如 extraRisks）时用默认值，不要整份面板数据解码失败变空白
extension PanelData {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        mediumHead = try c.decodeIfPresent(IPHead.self, forKey: .mediumHead)
        largeHead = try c.decodeIfPresent(IPHead.self, forKey: .largeHead)
        ip = try c.decodeIfPresent(String.self, forKey: .ip) ?? "—"
        countryCode = try c.decodeIfPresent(String.self, forKey: .countryCode) ?? ""
        city = try c.decodeIfPresent(String.self, forKey: .city) ?? ""
        asn = try c.decodeIfPresent(String.self, forKey: .asn) ?? ""
        org = try c.decodeIfPresent(String.self, forKey: .org) ?? ""
        typeLabel = try c.decodeIfPresent(String.self, forKey: .typeLabel) ?? ""
        nativeLabel = try c.decodeIfPresent(String.self, forKey: .nativeLabel) ?? ""
        score = try c.decodeIfPresent(Int.self, forKey: .score)
        grade = try c.decodeIfPresent(String.self, forKey: .grade) ?? ""
        humanPct = try c.decodeIfPresent(Double.self, forKey: .humanPct)
        riskLine = try c.decodeIfPresent(String.self, forKey: .riskLine) ?? ""
        localV4 = try c.decodeIfPresent(String.self, forKey: .localV4)
        localV6 = try c.decodeIfPresent(String.self, forKey: .localV6)
        nodeV4 = try c.decodeIfPresent(String.self, forKey: .nodeV4)
        nodeV6 = try c.decodeIfPresent(String.self, forKey: .nodeV6)
        risks = try c.decodeIfPresent([RiskItem].self, forKey: .risks) ?? RiskItem.placeholders
        extraRisks = try c.decodeIfPresent([RiskItem].self, forKey: .extraRisks)
            ?? RiskItem.extraPlaceholders
        ai = try c.decodeIfPresent([ServiceItem].self, forKey: .ai) ?? []
        stream = try c.decodeIfPresent([ServiceItem].self, forKey: .stream) ?? []
        updatedAt = try c.decodeIfPresent(Date.self, forKey: .updatedAt) ?? Date()
    }
}

enum CountryName {
    static let map: [String: String] = [
        "US": "美国", "CN": "中国", "HK": "香港", "TW": "台湾", "JP": "日本", "KR": "韩国",
        "SG": "新加坡", "GB": "英国", "DE": "德国", "FR": "法国", "NL": "荷兰", "AU": "澳大利亚",
        "CA": "加拿大", "RU": "俄罗斯", "IN": "印度", "BR": "巴西", "ID": "印度尼西亚",
        "MY": "马来西亚", "TH": "泰国", "VN": "越南", "PH": "菲律宾", "IT": "意大利",
        "ES": "西班牙", "SE": "瑞典", "CH": "瑞士", "NO": "挪威", "FI": "芬兰", "DK": "丹麦",
        "PL": "波兰", "TR": "土耳其", "AE": "阿联酋", "IL": "以色列", "NZ": "新西兰",
        "MX": "墨西哥", "AR": "阿根廷", "CL": "智利", "ZA": "南非", "EG": "埃及",
        "UA": "乌克兰", "IE": "爱尔兰", "AT": "奥地利", "BE": "比利时", "CZ": "捷克",
        "PT": "葡萄牙", "GR": "希腊",
    ]
    static func of(_ cc: String) -> String { map[cc] ?? (cc.isEmpty ? "未知地区" : cc) }
}

func maskedIP(_ ip: String?, mask: Bool) -> String {
    guard let ip = ip, !ip.isEmpty else { return "—" }
    if !mask { return ip }
    if ip.contains(":") {
        let p = ip.split(separator: ":").map(String.init)
        return p.count > 1 ? "\(p[0])::\(p[p.count - 1])" : ip
    }
    let p = ip.split(separator: ".").map(String.init)
    return p.count == 4 ? "\(p[0]).***.***.\(p[3])" : ip
}

struct SubConfig: Codable, Identifiable {
    var name: String = ""
    var url: String = ""
    var resetDay: String = ""
    var totalGB: String = ""
    var id: String { url + name }
    enum CodingKeys: String, CodingKey { case name, url, resetDay, totalGB }
    init(name: String = "", url: String = "", resetDay: String = "", totalGB: String = "") {
        self.name = name; self.url = url; self.resetDay = resetDay; self.totalGB = totalGB
    }
    // 旧版本存的数据可能缺字段，缺了用空值，不要整表解码失败把链接丢掉
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        url = try c.decodeIfPresent(String.self, forKey: .url) ?? ""
        resetDay = try c.decodeIfPresent(String.self, forKey: .resetDay) ?? ""
        totalGB = try c.decodeIfPresent(String.self, forKey: .totalGB) ?? ""
    }
}

struct SubInfo: Codable, Identifiable {
    var name: String
    var used: Int64 = 0
    var total: Int64 = 0
    var expire: Int64 = 0
    var expireIsLongTerm: Bool = false
    var ok: Bool = false
    var nodeCount: Int = 0
    var todayUsed: Int64 = -1
    var history: [Int64] = []
    var resetDay: Int = 0
    var stale: Bool = false
    var error: String? = nil
    var updatedAt: Date = Date()
    var loading: Bool = false
    var id: String { name }
    enum CodingKeys: String, CodingKey {
        case name, used, total, expire, expireIsLongTerm, ok, nodeCount, todayUsed, history
        case resetDay, stale, error, updatedAt, loading
    }
    init(name: String) { self.name = name }
    // 旧缓存缺字段时用默认值，不要整条解码失败把卡片丢成空白
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? "订阅"
        used = try c.decodeIfPresent(Int64.self, forKey: .used) ?? 0
        total = try c.decodeIfPresent(Int64.self, forKey: .total) ?? 0
        expire = try c.decodeIfPresent(Int64.self, forKey: .expire) ?? 0
        expireIsLongTerm = try c.decodeIfPresent(Bool.self, forKey: .expireIsLongTerm) ?? false
        ok = try c.decodeIfPresent(Bool.self, forKey: .ok) ?? false
        nodeCount = try c.decodeIfPresent(Int.self, forKey: .nodeCount) ?? 0
        todayUsed = try c.decodeIfPresent(Int64.self, forKey: .todayUsed) ?? -1
        history = try c.decodeIfPresent([Int64].self, forKey: .history) ?? []
        resetDay = try c.decodeIfPresent(Int.self, forKey: .resetDay) ?? 0
        stale = try c.decodeIfPresent(Bool.self, forKey: .stale) ?? false
        error = try c.decodeIfPresent(String.self, forKey: .error)
        updatedAt = try c.decodeIfPresent(Date.self, forKey: .updatedAt) ?? Date()
        loading = false
    }
    // 到期显示：保留原始时间戳格式化具体日期（照 Egern 订阅组件口径：
    // expire 时间戳 -> 日期 + 倒计时；明确长期 -> 长期有效；解析不到 -> 到期 --，不误报长期）
    var expireDisplayText: String {
        if expire > 0 {
            let date = Date(timeIntervalSince1970: TimeInterval(expire))
            let f = DateFormatter()
            f.locale = Locale(identifier: "zh_CN")
            f.dateFormat = "yyyy-MM-dd"
            let day = f.string(from: date)
            let seconds = date.timeIntervalSinceNow
            if seconds <= 0 { return "已到期 \(day)" }
            if seconds < 86400 {
                return "到期 \(day) · \(max(1, Int(ceil(seconds / 3600))))小时"
            }
            return "到期 \(day) · \(Int(seconds / 86400))天"
        }
        return expireIsLongTerm ? "长期有效" : "到期 --"
    }
    var remaining: Int64 { max(0, total - used) }
    var ratio: Double { total > 0 ? min(1, Double(used) / Double(total)) : 0 }
    var remainRatio: Double { total > 0 ? min(1, Double(remaining) / Double(total)) : 0 }
}

func formatBytes(_ v: Int64) -> String {
    let units = ["B", "KB", "MB", "GB", "TB"]
    var x = Double(v)
    var i = 0
    while x >= 1024 && i < units.count - 1 { x /= 1024; i += 1 }
    if i == 0 { return "\(v) B" }
    return String(format: x >= 100 ? "%.0f %@" : "%.1f %@", x, units[i])
}
