# PANEL

配合 Loon 插件或直接联网显示指定节点的出口信息、风险检测、服务可用情况与订阅流量，带桌面小组件。

数据抓取模式：插件分流 / 直接联网，在设置页切换模式。

个人留档仓库仅限个人使用，其他人不得使用！！
Personal archive repository for personal use only. Others must not use it!!

## 插件

数据源一订阅链接：https://raw.githubusercontent.com/gerencangku/PANEL/main/PANEL.lpx

数据源二订阅链接：https://raw.githubusercontent.com/gerencangku/PANEL/main/PANEL2.lpx

两个插件都导入 Loon，各自在插件的策略选择里选要测的策略组，可选不同组。风险、AI、流媒体检测跟数据源一走。插件规则会覆盖同域名的其他分流。

## App

推送后由 GitHub Actions 自动编译未签名 IPA，在仓库 Actions 页面的构建产物里下载，用自己的签名工具安装。也可以用 Xcode 打开 PANEL.xcodeproj 自行编译。

订阅链接在 App 设置里填写，只保存在本机。

