import SwiftUI

struct Pill: View {
    var text: String
    var color: Color
    var fontSize: CGFloat = 11
    var body: some View {
        Text(text)
            .font(.system(size: fontSize, weight: .semibold))
            .foregroundColor(.white)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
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
                .minimumScaleFactor(0.8)
            Spacer()
            Pill(text: item.text, color: item.color, fontSize: 10)
        }
    }
}

struct ServicePill: View {
    var item: ServiceItem
    var body: some View {
        Pill(text: item.name, color: item.color, fontSize: 11)
            .frame(maxWidth: .infinity)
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
        .padding(.vertical, 3)
        .background(ip == nil ? Color.gray : Color(red: 0.20, green: 0.78, blue: 0.35))
        .clipShape(Capsule())
    }
}

struct HeaderView: View {
    var data: PanelData
    var mask: Bool
    var compact: Bool = false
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
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(maskedIP(data.ip, mask: mask))
                    .font(.system(size: compact ? 17 : 22, weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Spacer()
                if let score = data.score {
                    Pill(text: "\(score)分 \(data.grade)",
                         color: score >= 70 ? Color(red: 0.20, green: 0.78, blue: 0.35)
                              : score >= 50 ? Color(red: 1.0, green: 0.58, blue: 0.0)
                              : Color(red: 1.0, green: 0.23, blue: 0.19),
                         fontSize: 11)
                }
            }
            if !data.riskLine.isEmpty && !compact {
                Text(data.riskLine)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(Color(red: 1.0, green: 0.58, blue: 0.0))
            }
        }
    }
    var subtitle: String {
        var parts: [String] = []
        if !data.asn.isEmpty { parts.append(data.asn) }
        let orgShort = data.org.split(separator: " ").first.map(String.init) ?? ""
        if !orgShort.isEmpty { parts.append(orgShort) }
        if !data.nativeLabel.isEmpty { parts.append(data.nativeLabel) }
        if !data.typeLabel.isEmpty { parts.append(data.typeLabel) }
        if let h = data.humanPct { parts.append(String(format: "人类 %.1f%%", h)) }
        return parts.joined(separator: " · ")
    }
}
