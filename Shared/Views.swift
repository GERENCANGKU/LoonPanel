import SwiftUI

struct Pill: View {
    var text: String
    var color: Color
    var fontSize: CGFloat = 11
    var width: CGFloat? = nil
    var height: CGFloat = 20
    var body: some View {
        Text(text)
            .font(.system(size: fontSize, weight: .semibold))
            .foregroundColor(.white)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.horizontal, 7)
            .frame(width: width, height: height)
            .background(color)
            .clipShape(Capsule())
    }
}

struct RiskRow: View {
    var item: RiskItem
    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: item.level == 0 ? "checkmark.shield.fill"
                  : item.level == 3 ? "xmark.shield.fill"
                  : item.level == 4 ? "shield.fill" : "exclamationmark.shield.fill")
                .font(.system(size: 11))
                .foregroundColor(item.color)
            Text(item.name)
                .font(.system(size: 12, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity, alignment: .leading)
            Pill(text: item.text, color: item.color, fontSize: 10, width: 74)
        }
        .frame(height: 20)
    }
}

struct ServicePill: View {
    var item: ServiceItem
    var body: some View {
        HStack(spacing: 5) {
            if let brand = BrandIcons.image(for: iconKey) {
                Image(uiImage: brand)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 18, height: 18)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.white.opacity(0.18))
                        .frame(width: 18, height: 18)
                    Image(systemName: iconName)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.white)
                }
            }
            Text(item.name)
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.55)
                .padding(.horizontal, 4)
                .frame(maxWidth: .infinity)
                .frame(height: 20)
                .background(item.color)
                .clipShape(Capsule())
        }
        .frame(maxWidth: .infinity)
        .frame(height: 20)
    }
    var iconKey: String {
        switch item.name {
        case "ChatGPT": return "chatgpt"
        case "OpenAI": return "openai"
        case "Claude": return "claude"
        case "Anthropic": return "anthropic"
        case "Grok": return "grok"
        case "Perplexity": return "perplexity"
        case "Poe": return "poe"
        case "Muse": return "muse"
        case "Gemini": return "gemini"
        case "Netflix": return "netflix"
        case "YouTube": return "youtube"
        case "Disney+": return "disney"
        case "Prime": return "prime"
        case "Max": return "hbomax"
        case "Hulu": return "hulu"
        case "Spotify": return "spotify"
        case "TikTok": return "tiktok"
        case "Crunchy": return "crunchyroll"
        case "巴哈": return "bahamut"
        case "Abema": return "abema"
        case "BBC": return "bbc"
        default: return ""
        }
    }
    var iconName: String {
        switch item.name {
        case "ChatGPT": return "bubble.left.and.bubble.right.fill"
        case "OpenAI": return "cpu.fill"
        case "Claude": return "sparkles"
        case "Anthropic": return "a.circle.fill"
        case "Grok": return "bolt.fill"
        case "Perplexity": return "magnifyingglass"
        case "Poe": return "text.bubble.fill"
        case "Muse": return "infinity"
        case "Gemini": return "wand.and.stars"
        case "Netflix": return "play.fill"
        case "YouTube": return "play.rectangle.fill"
        case "Disney+": return "star.fill"
        case "Prime": return "bag.fill"
        case "Max", "Hulu", "Abema": return "tv.fill"
        case "Spotify", "TikTok": return "music.note"
        case "Crunchy": return "flame.fill"
        case "巴哈": return "gamecontroller.fill"
        case "BBC": return "antenna.radiowaves.left.and.right"
        default: return "globe"
        }
    }
}

struct IPBadge: View {
    var ip: String?
    var v6: Bool
    var mask: Bool
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: v6 ? "6.circle.fill" : "4.circle.fill")
                .font(.system(size: 10))
            Text(ip == nil ? (v6 ? "无 IPv6" : "—") : maskedIP(ip, mask: mask))
                .font(.system(size: 11))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Spacer()
        }
        .foregroundColor(.white)
        .padding(.horizontal, 7)
        .frame(maxWidth: .infinity)
        .frame(height: 22)
        .background(ip == nil ? Color.gray : Color(red: 0.20, green: 0.78, blue: 0.35))
        .clipShape(Capsule())
    }
}

struct ScoreBarView: View {
    var score: Int
    var grade: String
    static let segments: [(width: CGFloat, color: Color, label: String)] = [
        (30, Color(red: 1.00, green: 0.41, blue: 0.38), "D"),
        (20, Color(red: 1.00, green: 0.62, blue: 0.27), "C30"),
        (20, Color(red: 1.00, green: 0.80, blue: 0.20), "B50"),
        (15, Color(red: 0.48, green: 0.84, blue: 0.48), "A70"),
        (15, Color(red: 0.18, green: 0.71, blue: 0.40), "A+85"),
    ]
    var badgeColor: Color {
        if score >= 85 { return Color(red: 0.20, green: 0.78, blue: 0.35) }
        if score >= 70 { return Color(red: 0.19, green: 0.82, blue: 0.35) }
        if score >= 55 { return Color(red: 1.00, green: 0.58, blue: 0.00) }
        if score >= 40 { return Color(red: 1.00, green: 0.42, blue: 0.00) }
        return Color(red: 1.00, green: 0.23, blue: 0.19)
    }
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let pos = w * CGFloat(min(100, max(0, score))) / 100
            let badgeW: CGFloat = 68
            let badgeX = min(max(pos, badgeW / 2), max(badgeW / 2, w - badgeW / 2))
            VStack(alignment: .leading, spacing: 1) {
                ZStack(alignment: .topLeading) {
                    Pill(text: "\(score)分 \(grade)", color: badgeColor, fontSize: 11)
                        .frame(width: badgeW)
                        .offset(x: badgeX - badgeW / 2)
                    Text("▼")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(badgeColor)
                        .offset(x: pos - 5, y: 17)
                }
                .frame(height: 27)
                HStack(spacing: 2) {
                    ForEach(Array(Self.segments.enumerated()), id: \.offset) { _, seg in
                        RoundedRectangle(cornerRadius: 3)
                            .fill(seg.color)
                            .frame(width: max(4, (w - 8) * seg.width / 100), height: 6)
                    }
                }
                HStack(spacing: 2) {
                    ForEach(Array(Self.segments.enumerated()), id: \.offset) { _, seg in
                        Text(seg.label)
                            .font(.system(size: 9))
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .frame(width: max(4, (w - 8) * seg.width / 100), alignment: .leading)
                    }
                }
            }
        }
        .frame(height: 48)
    }
}

struct HeaderView: View {
    var data: PanelData
    var mask: Bool
    var compact: Bool = false
    var showScoreBar: Bool = false
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text("\(data.flag) \(data.place)")
                    .font(.system(size: compact ? 14 : 16, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer()
                Text("更新 \(data.updateText)")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(maskedIP(data.ip, mask: mask))
                        .font(.system(size: compact ? 17 : 22, weight: .bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    if !subtitle.isEmpty {
                        Text(subtitle)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                    }
                    if !data.riskLine.isEmpty && (!compact || showScoreBar) {
                        Text(data.riskLine)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(Color(red: 1.0, green: 0.58, blue: 0.0))
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if showScoreBar, let score = data.score {
                    ScoreBarView(score: score, grade: data.grade)
                        .frame(maxWidth: .infinity)
                } else if let score = data.score {
                    Pill(text: "\(score)分 \(data.grade)",
                         color: score >= 70 ? Color(red: 0.20, green: 0.78, blue: 0.35)
                              : score >= 50 ? Color(red: 1.0, green: 0.58, blue: 0.0)
                              : Color(red: 1.0, green: 0.23, blue: 0.19),
                         fontSize: 11)
                }
            }
        }
    }
    var subtitle: String {
        var parts: [String] = []
        if !data.asn.isEmpty { parts.append(data.asn) }
        let orgName = Self.cleanOrg(data.org, limit: compact ? 14 : 22)
        if !orgName.isEmpty { parts.append(orgName) }
        if !data.nativeLabel.isEmpty { parts.append(data.nativeLabel) }
        if !data.typeLabel.isEmpty { parts.append(data.typeLabel) }
        if let h = data.humanPct { parts.append(String(format: "人类 %.1f%%", h)) }
        return parts.joined(separator: " · ")
    }
    static func cleanOrg(_ raw: String, limit: Int) -> String {
        var s = raw.trimmingCharacters(in: .whitespaces)
        if s.hasPrefix("AS"), let sp = s.firstIndex(of: " "),
           s[s.index(s.startIndex, offsetBy: 2)..<sp].allSatisfy({ $0.isNumber }) {
            s = String(s[s.index(after: sp)...])
        }
        for suffix in [", Inc.", ", Inc", " Inc.", " LLC", ", LLC", " Ltd.", ", Ltd.",
                       " Corporation", " Company", ", Co.", " GmbH", " B.V.", " Pte. Ltd."] {
            if s.hasSuffix(suffix) { s = String(s.dropLast(suffix.count)) }
        }
        s = s.trimmingCharacters(in: CharacterSet(charactersIn: " ,."))
        if s.count > limit { s = String(s.prefix(limit)) + "…" }
        return s
    }
}


extension PanelData {
    var mediumHeadOrFallback: IPHead {
        if let h = mediumHead { return h }
        var h = IPHead()
        h.ip = ip; h.countryCode = countryCode; h.city = city
        h.asn = asn; h.org = org; h.typeLabel = typeLabel; h.nativeLabel = nativeLabel
        return h
    }
    var largeHeadOrFallback: IPHead {
        if let h = largeHead { return h }
        var h = IPHead()
        h.ip = ip; h.countryCode = countryCode; h.city = city
        h.asn = asn; h.org = org; h.typeLabel = typeLabel; h.nativeLabel = nativeLabel
        h.score = score; h.grade = grade; h.humanPct = humanPct; h.riskLine = riskLine
        return h
    }
}

struct MediumHeaderView: View {
    var data: PanelData
    var mask: Bool
    var compact: Bool = false
    var body: some View {
        let head = data.mediumHeadOrFallback
        let worst = data.risks.filter { $0.level < 4 }.max { $0.level < $1.level }
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text("\(head.flag) \(head.place)")
                    .font(.system(size: compact ? 14 : 16, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer()
                Text("更新 \(data.updateText)")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(maskedIP(head.ip, mask: mask))
                        .font(.system(size: compact ? 17 : 22, weight: .bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    if !subtitle(head).isEmpty {
                        Text(subtitle(head))
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.secondary)
                            .lineLimit(2)
                            .minimumScaleFactor(0.8)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if let worst = worst {
                    Pill(text: worst.text, color: worst.color, fontSize: 11)
                } else if !head.typeLabel.isEmpty {
                    Pill(text: head.typeLabel,
                         color: head.typeLabel == "家宽"
                             ? Color(red: 0.20, green: 0.78, blue: 0.35)
                             : Color(red: 1.0, green: 0.58, blue: 0.0),
                         fontSize: 11)
                }
            }
        }
    }
    func subtitle(_ head: IPHead) -> String {
        var parts: [String] = []
        if !head.asn.isEmpty { parts.append(head.asn) }
        let orgName = HeaderView.cleanOrg(head.org, limit: compact ? 24 : 48)
        if !orgName.isEmpty { parts.append(orgName) }
        if !head.typeLabel.isEmpty { parts.append(head.typeLabel) }
        if !head.nativeLabel.isEmpty { parts.append(head.nativeLabel) }
        return parts.joined(separator: " · ")
    }
}

struct LargeHeaderView: View {
    var data: PanelData
    var mask: Bool
    var compact: Bool = false
    var body: some View {
        let head = data.largeHeadOrFallback
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text("\(head.flag) \(head.place)")
                    .font(.system(size: compact ? 14 : 15, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer()
                Text("更新 \(data.updateText)")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(maskedIP(head.ip, mask: mask))
                        .font(.system(size: compact ? 17 : 19, weight: .bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    if !subtitle(head).isEmpty {
                        Text(subtitle(head))
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.secondary)
                            .lineLimit(2)
                            .minimumScaleFactor(0.8)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if !head.riskLine.isEmpty {
                        Text(head.riskLine)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(Color(red: 1.0, green: 0.58, blue: 0.0))
                            .lineLimit(2)
                            .minimumScaleFactor(0.8)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if let score = head.score {
                    ScoreBarView(score: score, grade: head.grade)
                        .frame(maxWidth: .infinity)
                }
            }
        }
    }
    func subtitle(_ head: IPHead) -> String {
        var parts: [String] = []
        if !head.asn.isEmpty { parts.append(head.asn) }
        if !head.nativeLabel.isEmpty { parts.append(head.nativeLabel) }
        if !head.typeLabel.isEmpty { parts.append(head.typeLabel) }
        if let h = head.humanPct { parts.append(String(format: "人类 %.1f%%", h)) }
        return parts.joined(separator: " · ")
    }
}

// App 内两个 IP 头共用同一套中号式排版；数据源仍各自独立。
// 桌面小组件继续用上面的 MediumHeaderView / LargeHeaderView，不受影响。
struct UnifiedIPHeaderView: View {
    enum Source { case medium, large }
    var data: PanelData
    var mask: Bool
    var source: Source

    var head: IPHead {
        source == .medium ? data.mediumHeadOrFallback : data.largeHeadOrFallback
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text("\(head.flag) \(head.place)")
                    .font(.system(size: 15, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer()
                Text("更新 \(data.updateText)")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }
            HStack(alignment: .center, spacing: 8) {
                Text(maskedIP(head.ip, mask: mask))
                    .font(.system(size: 19, weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                    .layoutPriority(1)
                if !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                        .minimumScaleFactor(0.55)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    Spacer()
                }
                badge
            }
        }
    }

    // ASN · 服务商 · 家宽/机房 · 原生/广播（头二另带人类%），长服务商名靠缩字号/换行完整显示
    var subtitle: String {
        var parts: [String] = []
        if !head.asn.isEmpty { parts.append(head.asn) }
        let orgName = HeaderView.cleanOrg(head.org, limit: 80)
        if !orgName.isEmpty { parts.append(orgName) }
        if !head.typeLabel.isEmpty { parts.append(head.typeLabel) }
        if !head.nativeLabel.isEmpty { parts.append(head.nativeLabel) }
        if source == .large, let h = head.humanPct {
            parts.append(String(format: "人类 %.1f%%", h))
        }
        return parts.joined(separator: " · ")
    }

    @ViewBuilder
    var badge: some View {
        if source == .large, let score = head.score {
            Pill(text: head.grade.isEmpty ? "\(score)分" : "\(score)分 \(head.grade)",
                 color: score >= 70 ? Color(red: 0.20, green: 0.78, blue: 0.35)
                      : score >= 50 ? Color(red: 1.0, green: 0.58, blue: 0.0)
                      : Color(red: 1.0, green: 0.23, blue: 0.19),
                 fontSize: 11)
        } else if let worst = data.risks.filter({ $0.level < 4 }).max(by: { $0.level < $1.level }) {
            Pill(text: worst.text, color: worst.color, fontSize: 11)
        } else if !head.typeLabel.isEmpty {
            Pill(text: head.typeLabel,
                 color: head.typeLabel == "家宽"
                     ? Color(red: 0.20, green: 0.78, blue: 0.35)
                     : Color(red: 1.0, green: 0.58, blue: 0.0),
                 fontSize: 11)
        }
    }
}


// 等宽行网格：不用 LazyVGrid 的 flexible 列（会被内容最小宽度撑得不等宽），
// 改成逐行 HStack，每格 maxWidth .infinity 等分，末行补空位保持列宽一致。
struct ServiceGrid: View {
    var items: [ServiceItem]
    var columns: Int
    var spacing: CGFloat = 6
    var rowSpacing: CGFloat? = nil
    var body: some View {
        VStack(spacing: rowSpacing ?? spacing) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack(spacing: spacing) {
                    ForEach(row) { item in
                        ServicePill(item: item)
                            .frame(maxWidth: .infinity)
                    }
                    ForEach(0..<(columns - row.count), id: \.self) { _ in
                        Color.clear
                            .frame(maxWidth: .infinity)
                            .frame(height: 20)
                    }
                }
            }
        }
    }
    var rows: [[ServiceItem]] {
        stride(from: 0, to: items.count, by: columns).map {
            Array(items[$0..<min($0 + columns, items.count)])
        }
    }
}
