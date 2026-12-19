import Foundation
import UserNotifications

// 流量/到期本地通知 + 角标。后台受 iOS 限制：打开 App 刷新到数据时检查，
// 到期提醒另外提前排程，到点系统自己发，不开 App 也能收到。
enum Notifier {
    enum BadgeMode: String {
        case remain
        case risk
        case off
    }

    static var enabled: Bool {
        Store.defaults.object(forKey: "notifyEnabled") as? Bool ?? true
    }
    static var threshold: Int {
        let v = Store.defaults.integer(forKey: "notifyThreshold")
        return v > 0 ? v : 20
    }
    static var badgeMode: BadgeMode {
        BadgeMode(rawValue: Store.defaults.string(forKey: "badgeMode") ?? "") ?? .remain
    }

    static func requestPermission() {
        UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    // 首次开启时请求权限，之后不再重复弹
    static func requestPermissionIfNeeded() {
        guard enabled || badgeMode != .off,
              !Store.defaults.bool(forKey: "notifyAsked") else { return }
        Store.defaults.set(true, forKey: "notifyAsked")
        requestPermission()
    }

    // 角标两种数据分别缓存，切换模式或另一类数据刷新时不会互相覆盖。
    static func refreshBadge() {
        let center = UNUserNotificationCenter.current()
        let count: Int
        switch badgeMode {
        case .remain:
            count = Store.defaults.object(forKey: "badgeRemain") as? Int ?? 0
        case .risk:
            count = Store.defaults.object(forKey: "badgeRisk") as? Int ?? 0
        case .off:
            count = 0
        }
        center.setBadgeCount(count) { _ in }
    }

    static func updateRiskBadge(risks: [RiskItem]) {
        let detected = risks.filter { $0.level < 4 }
        if let worst = detected.max(by: {
            if $0.level != $1.level { return $0.level < $1.level }
            return ($0.riskScore ?? 0) < ($1.riskScore ?? 0)
        }), let score = worst.riskScore {
            Store.defaults.set(score, forKey: "badgeRisk")
        } else {
            Store.defaults.removeObject(forKey: "badgeRisk")
        }
        refreshBadge()
    }

    static func check(subs: [SubInfo]) {
        let center = UNUserNotificationCenter.current()
        let valid = subs.filter { $0.ok && $0.total > 0 }
        // 先更新剩余百分比缓存，再按所选模式显示，避免覆盖风险角标。
        if let minRatio = valid.map({ $0.remainRatio }).min() {
            Store.defaults.set(Int((minRatio * 100).rounded()), forKey: "badgeRemain")
        } else if !subs.isEmpty {
            Store.defaults.removeObject(forKey: "badgeRemain")
        }
        refreshBadge()
        guard enabled else {
            center.removeAllPendingNotificationRequests()
            return
        }
        for sub in valid {
            checkTraffic(sub, center: center)
            checkExpire(sub, center: center)
        }
    }

    // 剩余低于阈值（默认 20%）提醒一次，低于 10% 再提醒一次；
    // 流量恢复到阈值以上后重置，下次再低还会提醒，不会每次刷新都弹
    private static func checkTraffic(_ sub: SubInfo, center: UNUserNotificationCenter) {
        let pct = Int((sub.remainRatio * 100).rounded())
        let key = "notifyTraffic.\(sub.name)"
        let last = Store.defaults.integer(forKey: key)  // 0 未提醒 1 阈值档 2 紧急档
        let level = pct < 10 ? 2 : (pct < threshold ? 1 : 0)
        if level == 0 {
            if last != 0 { Store.defaults.set(0, forKey: key) }
            return
        }
        guard level > last else { return }
        Store.defaults.set(level, forKey: key)
        let content = UNMutableNotificationContent()
        content.title = level == 2 ? "流量快用完了" : "流量不多了"
        content.body = "\(sub.name) 还剩 \(formatBytes(sub.remaining))（\(pct)%），注意续费或省着用。"
        content.sound = .default
        center.add(UNNotificationRequest(
            identifier: "traffic.\(sub.name).\(level)",
            content: content, trigger: nil))
    }

    // 到期前 3 天和 1 天各提醒一次：还没到提醒日就提前排程（早上 9 点），
    // 已经进入窗口的立即提醒一次，同一到期时间不重复
    private static func checkExpire(_ sub: SubInfo, center: UNUserNotificationCenter) {
        guard sub.expire > 0 else { return }
        let expireDate = Date(timeIntervalSince1970: TimeInterval(sub.expire))
        let daysLeft = expireDate.timeIntervalSinceNow / 86400
        guard daysLeft > 0 else { return }
        for days in [3, 1] {
            let id = "expire.\(sub.name).\(sub.expire).\(days)"
            let content = UNMutableNotificationContent()
            content.title = "订阅快到期了"
            content.body = "\(sub.name) 还有 \(days) 天到期，记得续费。"
            content.sound = .default
            if daysLeft <= Double(days) {
                let key = "notifyExpire.\(id)"
                guard !Store.defaults.bool(forKey: key) else { continue }
                Store.defaults.set(true, forKey: key)
                // 立即提醒时文案按实际剩余天数
                let actual = max(1, Int(ceil(daysLeft)))
                content.body = "\(sub.name) 还有 \(actual) 天到期，记得续费。"
                center.add(UNNotificationRequest(identifier: id, content: content, trigger: nil))
            } else {
                var fire = Calendar.current.date(byAdding: .day, value: -days, to: expireDate) ?? expireDate
                fire = Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: fire) ?? fire
                guard fire > Date() else { continue }
                let comps = Calendar.current.dateComponents(
                    [.year, .month, .day, .hour, .minute], from: fire)
                center.add(UNNotificationRequest(
                    identifier: id, content: content,
                    trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)))
            }
        }
    }
}
