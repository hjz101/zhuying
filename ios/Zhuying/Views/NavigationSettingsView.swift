import SwiftUI

struct NavigationSettingsView: View {
    @Environment(\.themeAppearance) private var appAppearance
    @EnvironmentObject private var navigation: NavigationStore
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                AppPageHeader(title: "常用的，放在手边。", subtitle: "四页掀页导航，把常用入口收进更多菜单。", icon: "rectangle.bottomthird.inset.filled")
                AppSettingsCard("快捷入口", icon: "checklist") {
                    Text("封面、书架、书源、设置固定为四页。底部更多菜单可置顶两个快捷入口；其余功能始终保留在全部入口中。")
                        .font(.system(size: 11)).foregroundStyle(appAppearance.palette.muted).lineSpacing(5)
                    ForEach(AppTab.optional) { tab in
                        Toggle(isOn: Binding(get: { navigation.shortcuts.contains(tab) }, set: { navigation.setVisible(tab, $0) })) {
                            ThemeLabel(tab.title, systemImage: tab.icon)
                        }.font(.system(size: 14))
                            .disabled(!navigation.shortcuts.contains(tab) && !navigation.canAddShortcut)
                            .accessibilityIdentifier("nav-toggle-\(tab.rawValue)")
                    }
                    Text("已置顶 \(navigation.shortcuts.count) / 2 项").font(.system(size: 10)).foregroundStyle(appAppearance.palette.muted)
                        .accessibilityIdentifier("navItemCount")
                }
                AppSettingsCard("快捷入口顺序", icon: "arrow.up.arrow.down") {
                    ForEach(navigation.shortcuts) { tab in orderRow(tab, fixed: false) }
                    Text("已有的选择与顺序会保留。搜索、发现、足迹和工具无需置顶也能从更多菜单打开。")
                        .font(.system(size: 11)).foregroundStyle(appAppearance.palette.muted).lineSpacing(5)
                }
                AppSettingsCard("导航显示方式", icon: "rectangle.compress.vertical") {
                    Toggle("滑动时自动收起导航", isOn: $navigation.autoCollapse)
                        .font(.system(size: 13)).accessibilityIdentifier("navAutoCollapse")
                    Text("关闭时固定展开；开启后在首页上滑浏览时收起，下滑或轻触当前页胶囊展开，更多入口持续可用。")
                        .font(.system(size: 11)).foregroundStyle(appAppearance.palette.muted).lineSpacing(5)
                }
                AppSettingsCard("掀页手势", icon: "hand.draw") {
                    Text("在底部页签或屏幕边缘左右划动切换四页；封面还支持在主体横划选页、向上掀开阅读。书源行的左右滑动和子页面返回手势保持原样。")
                        .font(.system(size: 12)).lineSpacing(6)
                    Text("iOS 26 及以上使用系统玻璃材质；较早系统使用系统半透明材质。降低透明度与减少动态效果跟随辅助功能设置。")
                        .font(.system(size: 11)).foregroundStyle(appAppearance.palette.muted).lineSpacing(5)
                }
                Button("恢复默认导航") { navigation.reset() }.buttonStyle(PrimaryButtonStyle(filled: false))
                    .accessibilityIdentifier("resetNavigation")
                ThemeLabel("选择自动保存在当前设备", systemImage: "checkmark.circle").font(.system(size: 11))
                    .foregroundStyle(appAppearance.palette.muted).frame(maxWidth: .infinity)
            }.padding(22)
        }.appPageStyle().navigationTitle("底部导航").navigationBarTitleDisplayMode(.inline)
    }
    private func orderRow(_ tab: AppTab, fixed: Bool) -> some View {
        HStack {
            ThemeLabel(tab.title, systemImage: tab.icon).font(.system(size: 13))
            Spacer()
            if fixed { Text("固定显示").font(.system(size: 10)).foregroundStyle(appAppearance.palette.muted) }
            else {
                Button { navigation.move(tab, by: -1) } label: { ThemeIcon(systemName: "chevron.up").frame(width: 44, height: 44) }
                    .disabled(navigation.shortcuts.first == tab).accessibilityLabel("上移\(tab.title)")
                    .accessibilityIdentifier("nav-move-\(tab.rawValue)-up")
                Button { navigation.move(tab, by: 1) } label: { ThemeIcon(systemName: "chevron.down").frame(width: 44, height: 44) }
                    .disabled(navigation.shortcuts.last == tab).accessibilityLabel("下移\(tab.title)")
            }
        }.frame(minHeight: 44)
    }
}
