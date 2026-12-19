import SwiftUI
import UIKit

struct SettingsView: View {
    @State private var currentIcon: String? = UIApplication.shared.alternateIconName
    @Binding var maskIP: Bool
    @Binding var subURL1: String
    @Binding var subURL2: String
    @Environment(\.dismiss) private var dismiss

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
                Section("订阅流量") {
                    TextField("订阅 1 链接", text: $subURL1)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                    TextField("订阅 2 链接", text: $subURL2)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                    Text("链接只保存在本机。")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
                Section("说明") {
                    Text("检测流量由 Loon 插件按所选策略组转发，换节点后下拉刷新即可。")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("设置")
            .onAppear { currentIcon = UIApplication.shared.alternateIconName }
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
}
