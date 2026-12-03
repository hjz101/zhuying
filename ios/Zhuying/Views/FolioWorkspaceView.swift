import SwiftUI

struct FolioPageHeading: View {
    @Environment(\.themeAppearance) private var appearance
    var title: String
    var subtitle: String
    var index: Int
    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack {
                Text("竹影 · \(index == 2 ? "藏书" : index == 3 ? "工作台" : "偏好")").tracking(2)
                Spacer()
                Text(String(format: "%02d / 04", index)).monospacedDigit().tracking(2)
            }.font(.system(size: 10)).foregroundStyle(appearance.palette.muted)
            Text(title).font(.system(size: 32, weight: .medium, design: .serif)).tracking(2)
            Text(subtitle).font(.system(size: 12)).foregroundStyle(appearance.palette.muted)
        }.foregroundStyle(appearance.palette.green).frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct FolioSettingRow: View {
    @Environment(\.themeAppearance) private var appearance
    var title: String
    var detail: String = ""
    var body: some View {
        HStack(spacing: 12) {
            Text(title).font(.system(size: 15))
            Spacer(minLength: 4)
            Text(detail).font(.system(size: 11)).foregroundStyle(appearance.palette.muted).lineLimit(2).multilineTextAlignment(.trailing)
            ThemeIcon(systemName: "chevron.right").font(.system(size: 10)).foregroundStyle(appearance.palette.muted)
        }.frame(minHeight: 56).contentShape(Rectangle())
            .overlay(alignment: .bottom) { Rectangle().fill(appearance.palette.line).frame(height: 0.5) }
            .foregroundStyle(appearance.palette.green)
    }
}

/// A workspace for the app's existing rich-text renderer and editors. Changes
/// made here are the same preferences that the real reading page consumes.
struct FolioRichTextWorkspace: View {
    @Environment(\.themeAppearance) private var appearance
    @EnvironmentObject private var library: LibraryStore
    private let features = ["highlight", "titleDesign", "comments", "typography", "fonts", "themes", "purify"]
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HStack {
                    Text("文字，也有自己的表情。").font(.system(size: 23, design: .serif))
                    Spacer(minLength: 0)
                }
                ReadingSettingsPreview(settings: library.settings)
                    .accessibilityIdentifier("folioRichTextPreview")
                VStack(spacing: 0) {
                    ForEach(features, id: \.self) { id in
                        let feature = FeatureCatalog.feature(id)
                        NavigationLink { FeatureDemoView(feature: feature) } label: {
                            FolioSettingRow(title: feature.title, detail: detail(id))
                        }.buttonStyle(.plain).accessibilityIdentifier("folio-rich-\(id)")
                    }
                }
                Text("这里的设置直接用于正文。原有的规则编辑、导入、排序和个人样式均保留。")
                    .font(.system(size: 11)).foregroundStyle(appearance.palette.muted).lineSpacing(5)
            }.padding(.horizontal, 22).padding(.top, 12).padding(.bottom, 24)
        }.accessibilityIdentifier("folioRichTextWorkspace")
            .appPageStyle().navigationTitle("正文与样式").navigationBarTitleDisplayMode(.inline)
    }
    private func detail(_ id: String) -> String {
        switch id {
        case "highlight": "高亮 · 诗词 · 首字下沉"
        case "titleDesign": "样式 · CSS · 导入"
        case "comments": "气泡与评论卡片"
        case "typography": "字号 · 行距 · 留白"
        case "fonts": "系统与本地字体"
        case "themes": "整套与自定义搭配"
        default: "替换与净化规则"
        }
    }
}
