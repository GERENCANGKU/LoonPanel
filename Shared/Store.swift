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
}
