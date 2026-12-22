import SwiftUI

struct SettingsView: View {
    @State private var saveStatus: String?
    @AppStorage("mediumAutoMin", store: Store.defaults) private var mediumAutoMin = 10
    @AppStorage("largeAutoMin", store: Store.defaults) private var largeAutoMin = 10
    @AppStorage("subAutoMin", store: Store.defaults) private var subAutoMin = 60
    @AppStorage("notifyEnabled", store: Store.defaults) private var notifyEnabled = true
    @AppStorage("notifyThreshold", store: Store.defaults) private var notifyThreshold = 20
    @AppStorage("badgeMode", store: Store.defaults) private var badgeMode = "remain"
    @AppStorage("fetchMode", store: Store.defaults) private var fetchMode = "plugin"
    @Binding var maskIP: Bool
    @Binding var subConfigs: [SubConfig]
    // 表单草稿：只有点完成/保存才写回，下拉关闭丢弃
    @State private var draftConfigs: [SubConfig] = []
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
                Section("数据抓取模式") {
                    Picker("模式", selection: $fetchMode) {
                        Text("插件分流").tag("plugin")
                        Text("直接联网").tag("direct")
                    }
                    .pickerStyle(.segmented)
                    Text(fetchMode == "direct"
                         ? "直接联网：不装插件也能抓，出口跟随 Loon 当时的规则，关掉 Loon 测真实 IP；没法指定测哪个策略组，两个头可能测到同一个出口。"
                         : "插件分流：检测域名由 Loon 插件指到所选策略组，两个头可测不同出口。")
                        .font(.footnote)
                        .foregroundColor(.secondary)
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
                        let back = saveSubscriptions()
                        saveStatus = back > 0 ? "已保存 \(back) 个订阅，返回首页查看流量。"
                                              : "没有保存成功，请检查链接是否填在订阅链接栏。"
                        if back > 0 { dismiss() }
                    }
                    if let saveStatus {
                        Text(saveStatus)
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                    Text("链接只保存在本机，点右上角完成或保存订阅才保存，下拉关闭不保存。覆盖安装不影响，签名时不要改 Bundle ID。")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
                Section("说明") {
                    Text(fetchMode == "direct"
                         ? "直接联网模式下检测流量不经插件转发，换节点后下拉刷新即可。"
                         : "检测流量由 Loon 插件按所选策略组转发，换节点后下拉刷新即可。")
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
                // 页面状态为空但本机存了链接时，先把存的读回来再显示
                let stored = Store.loadSubConfigs()
                draftConfigs = stored.contains(where: {
                    !$0.url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                }) ? stored : subConfigs
                while draftConfigs.count < 4 { draftConfigs.append(SubConfig()) }
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") {
                        // 点完成自动保存，不用再单独点保存订阅
                        _ = saveSubscriptions()
                        dismiss()
                    }
                }
            }
        }
    }
}

extension SettingsView {
    // 保存订阅并读回验证，返回读到的条数；全空不覆盖已有链接（Store 内逻辑）
    func saveSubscriptions() -> Int {
        Store.saveSubConfigs(draftConfigs)
        subConfigs = Store.loadSubConfigs()
        return Store.loadSubConfigs().filter {
            !$0.url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }.count
    }

    func intervalPicker(_ title: String, selection: Binding<Int>) -> some View {
        Picker(title, selection: selection) {
            Text("关闭").tag(0)
            ForEach([1, 3, 5, 10, 15, 30, 60, 120], id: \.self) { m in
                Text("\(m) 分钟").tag(m)
            }
        }
    }

    func configBinding(_ index: Int, _ keyPath: WritableKeyPath<SubConfig, String>) -> Binding<String> {
        Binding(
            get: { index < draftConfigs.count ? draftConfigs[index][keyPath: keyPath] : "" },
            set: {
                while draftConfigs.count <= index { draftConfigs.append(SubConfig()) }
                draftConfigs[index][keyPath: keyPath] = $0
            }
        )
    }
}
