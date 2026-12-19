import SwiftUI
import UIKit

struct SettingsView: View {
    @State private var currentIcon: String? = UIApplication.shared.alternateIconName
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
                Section("App 图标") {
                    iconRow(name: "默认", iconName: nil)
                    iconRow(name: "图标2", iconName: "AppIcon2")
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
                    Text("链接只保存在本机，不填的订阅不显示。")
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
    @ViewBuilder
    func iconRow(name: String, iconName: String?) -> some View {
        Button {
            guard UIApplication.shared.supportsAlternateIcons,
                  UIApplication.shared.alternateIconName != iconName else { return }
            UIApplication.shared.setAlternateIconName(iconName) { _ in
                currentIcon = UIApplication.shared.alternateIconName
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
