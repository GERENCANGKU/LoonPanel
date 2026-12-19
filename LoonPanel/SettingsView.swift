import SwiftUI
import UIKit

struct SettingsView: View {
    @State private var currentIcon: String? = UIApplication.shared.alternateIconName
    @State private var iconError: String?
    @State private var iconHint: String?
    @State private var saveStatus: String?
    @AppStorage("mediumAutoMin", store: Store.defaults) private var mediumAutoMin = 10
    @AppStorage("largeAutoMin", store: Store.defaults) private var largeAutoMin = 10
    @AppStorage("subAutoMin", store: Store.defaults) private var subAutoMin = 60
    @AppStorage("notifyEnabled", store: Store.defaults) private var notifyEnabled = true
    @AppStorage("notifyThreshold", store: Store.defaults) private var notifyThreshold = 20
    @AppStorage("badgeMode", store: Store.defaults) private var badgeMode = "remain"
    @Binding var maskIP: Bool
    @Binding var subConfigs: [SubConfig]
    @Environment(\.dismiss) private var dismiss

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "-"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("显示") {
                    Toggle("遮住 IP 中间段", isOn: $maskIP)
                }
                Section("自动刷新（App 前台时）") {
                    intervalPicker("中号卡", selection: $mediumAutoMin)
                    intervalPicker("大号卡", selection: $largeAutoMin)
                    intervalPicker("订阅流量", selection: $subAutoMin)
                }
                Section("通知和角标") {
                    Toggle("流量/到期通知", isOn: $notifyEnabled)
                        .onChange(of: notifyEnabled) { _, on in
                            if on {
                                Store.defaults.set(true, forKey: "notifyAsked")
                                Notifier.requestPermission()
                            } else {
                                Notifier.check(subs: [])
                            }
                        }
                    Picker("流量低于多少提醒", selection: $notifyThreshold) {
                        ForEach([10, 20, 30, 50], id: \.self) { p in
                            Text("\(p)%").tag(p)
                        }
                    }
                    .disabled(!notifyEnabled)
                    Picker("角标显示", selection: $badgeMode) {
                        Text("剩余百分比").tag("remain")
                        Text("风险系数").tag("risk")
                        Text("关闭").tag("off")
                    }
                    .onChange(of: badgeMode) { _, mode in
                        if mode != "off" {
                            Store.defaults.set(true, forKey: "notifyAsked")
                            Notifier.requestPermission()
                        }
                        Notifier.refreshBadge()
                    }
                    Text("剩余低于所选百分比提醒一次，低于 10% 再提醒一次；到期前 3 天和 1 天各提醒一次。角标可显示剩余百分比最低的订阅，或八家风险检测的最严重分数。打开 App 刷新数据时检查，到期提醒会提前排程。")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
                Section("App 图标") {
                    iconRow(name: "默认（黑猫）", iconName: nil)
                    iconRow(name: "图标2（黄猫）", iconName: "AppIcon2")
                    if let iconError {
                        Text(iconError)
                            .font(.footnote)
                            .foregroundColor(.red)
                    }
                    if let iconHint {
                        Text(iconHint)
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                    Text("当前图标：\(currentIcon == nil ? "默认" : (currentIcon ?? "")) · 支持切换：\(UIApplication.shared.supportsAlternateIcons ? "是" : "否")")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                    Text(iconDiagnostics)
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
                ForEach(0..<4, id: \.self) { index in
                    Section("订阅 \(index + 1)") {
                        TextField("名称（可空）", text: configBinding(index, \.name))
                        TextField("订阅链接", text: configBinding(index, \.url))
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .keyboardType(.URL)
                        HStack {
                            TextField("重置日 1-31（可空）", text: configBinding(index, \.resetDay))
                                .keyboardType(.numberPad)
                            TextField("总量 GB（可空）", text: configBinding(index, \.totalGB))
                                .keyboardType(.decimalPad)
                        }
                    }
                }
                Section {
                    Button("保存订阅") {
                        Store.saveSubConfigs(subConfigs)
                        // 保存后立刻读回验证，读到几条显示几条，没存住当场能看出来
                        let back = Store.loadSubConfigs().filter {
                            !$0.url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        }.count
                        saveStatus = back > 0 ? "已保存 \(back) 个订阅，返回首页查看流量。"
                                              : "没有保存成功，请检查链接是否填在订阅链接栏。"
                        if back > 0 { dismiss() }
                    }
                    if let saveStatus {
                        Text(saveStatus)
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                    Text("链接只保存在本机，填完点保存。覆盖安装不影响，签名时不要改 Bundle ID。")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
                Section("说明") {
                    Text("检测流量由 Loon 插件按所选策略组转发，换节点后下拉刷新即可。")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
                Section {
                    HStack {
                        Text("版本")
                        Spacer()
                        Text(appVersion)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("设置")
            .onAppear {
                currentIcon = UIApplication.shared.alternateIconName
                // 页面状态为空但本机存了链接时，先把存的读回来再显示
                let stored = Store.loadSubConfigs()
                if stored.contains(where: {
                    !$0.url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                }) {
                    subConfigs = stored
                }
                while subConfigs.count < 4 { subConfigs.append(SubConfig()) }
            }
            .onDisappear { Store.saveSubConfigs(subConfigs) }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}

extension SettingsView {
    // 运行时诊断：签名工具若改了 Bundle ID 或删了备选图标声明/文件，这里能直接看出来
    var iconDiagnostics: String {
        let bundleID = Bundle.main.bundleIdentifier ?? "无"
        let icons = Bundle.main.infoDictionary?["CFBundleIcons"] as? [String: Any]
        let alternate = icons?["CFBundleAlternateIcons"] as? [String: Any]
        let declared = alternate?["AppIcon2"] != nil
        let fileExists = Bundle.main.path(forResource: "AppIcon2-60x60@3x", ofType: "png") != nil
            || Bundle.main.path(forResource: "AppIcon2-60x60@2x", ofType: "png") != nil
        return "诊断：Bundle ID \(bundleID) · 备选图标声明\(declared ? "有" : "无") · 图标文件\(fileExists ? "有" : "无")"
    }

    func intervalPicker(_ title: String, selection: Binding<Int>) -> some View {
        Picker(title, selection: selection) {
            Text("关闭").tag(0)
            ForEach([1, 3, 5, 10, 15, 30, 60, 120], id: \.self) { m in
                Text("\(m) 分钟").tag(m)
            }
        }
    }

    @ViewBuilder
    func iconRow(name: String, iconName: String?) -> some View {
        Button {
            guard UIApplication.shared.alternateIconName != iconName else {
                iconError = nil
                iconHint = "已经是这个图标了，点另一个可以切换。"
                return
            }
            guard UIApplication.shared.supportsAlternateIcons else {
                iconHint = nil
                iconError = "当前安装包不支持切换图标，请装最新版后重试。"
                return
            }
            iconError = nil
            iconHint = nil
            UIApplication.shared.setAlternateIconName(iconName) { error in
                DispatchQueue.main.async {
                    if let error {
                        currentIcon = UIApplication.shared.alternateIconName
                        let ns = error as NSError
                        iconError = "切换失败（\(ns.domain) \(ns.code)）：\(error.localizedDescription)"
                        return
                    }
                    // 回调报成功不等于已生效，延迟重读 alternateIconName 核对真实结果
                    iconHint = "正在切换到\(name)…"
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                        currentIcon = UIApplication.shared.alternateIconName
                        if currentIcon == iconName {
                            iconError = nil
                            iconHint = "已切换到\(name)，回桌面查看。"
                        } else {
                            iconHint = nil
                            iconError = "系统没有生效，当前仍是\(currentIcon == nil ? "默认图标" : (currentIcon ?? ""))。\(iconDiagnostics)"
                        }
                    }
                }
            }
        } label: {
            HStack {
                Text(name)
                    .foregroundColor(.primary)
                Spacer()
                if currentIcon == iconName {
                    Image(systemName: "checkmark")
                        .foregroundColor(.accentColor)
                }
            }
        }
    }

    func configBinding(_ index: Int, _ keyPath: WritableKeyPath<SubConfig, String>) -> Binding<String> {
        Binding(
            get: { index < subConfigs.count ? subConfigs[index][keyPath: keyPath] : "" },
            set: {
                while subConfigs.count <= index { subConfigs.append(SubConfig()) }
                subConfigs[index][keyPath: keyPath] = $0
                Store.saveSubConfigs(subConfigs)
            }
        )
    }
}
