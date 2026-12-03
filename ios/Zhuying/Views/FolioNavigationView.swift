import SwiftUI
import UIKit

/// Keeps visited stacks alive so search, statistics and in-progress tools retain
/// their state when moving between the four pages.
struct FolioNavigationView<Page: View, Player: View>: View {
    @Environment(\.themeAppearance) private var appearance
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @EnvironmentObject private var navigation: NavigationStore
    @Binding var selection: AppTab
    @ViewBuilder var page: (AppTab) -> Page
    @ViewBuilder var player: () -> Player
    @State private var roots = Set<AppTab>()
    @State private var collapsed = false
    @State private var bottomBarHeight: CGFloat = 64
    @State private var showMore = false
    @State private var pageTurn = FolioPageTurn()

    var body: some View {
        GeometryReader { geometry in
            FolioPageContainer(selection: selection) { tab in
                pageHost(tab)
                    .background(ThemeNavigationAppearance().frame(width: 0, height: 0))
            }
            .ignoresSafeArea()
            .keyframeAnimator(initialValue: 0.0, trigger: pageTurn) { content, angle in
                content.rotation3DEffect(.degrees(angle), axis: (x: 0, y: 1, z: 0), anchor: .leading, perspective: 0.25)
            } keyframes: { _ in
                MoveKeyframe(reduceMotion ? 0 : pageTurn.direction * 8)
                CubicKeyframe(0, duration: reduceMotion ? 0.01 : 0.32)
            }
            .overlay(alignment: .bottom) {
                bottomBar.background {
                    GeometryReader { bar in
                        Color.clear.preference(key: FolioBarHeightKey.self, value: bar.size.height)
                    }
                }
            }
            .simultaneousGesture(pageGesture(width: geometry.size.width, height: geometry.size.height))
        }
        .background(ThemeSurface().ignoresSafeArea())
        .onPreferenceChange(FolioBarHeightKey.self) { bottomBarHeight = $0 }
        .onChange(of: selection) { old, value in
            if old.folioIndex != value.folioIndex {
                pageTurn = FolioPageTurn(from: old.folioIndex, to: value.folioIndex)
            }
            collapsed = false
            showMore = false
        }
        .onChange(of: navigation.autoCollapse) { _, _ in collapsed = false }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.32), value: selection)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: collapsed)
    }

    @ViewBuilder private func pageHost(_ tab: AppTab) -> some View {
        if tab == .cover {
            page(tab)
                .onAppear { roots.insert(tab) }.onDisappear { roots.remove(tab) }
                .safeAreaInset(edge: .bottom, spacing: 0) { Color.clear.frame(height: bottomBarHeight) }
        } else {
            NavigationStack {
                page(tab)
                    .onAppear { roots.insert(tab) }.onDisappear { roots.remove(tab) }
            }
            .padding(.bottom, bottomBarHeight)
        }
    }

    private var bottomBar: some View {
        VStack(spacing: 8) {
            player()
            navigationBar
        }.padding(.bottom, 8)
    }

    private var navigationBar: some View {
        FolioGlassGroup {
            HStack(spacing: 10) {
                HStack(spacing: 2) {
                    ForEach(AppTab.folioPages.filter { !collapsed || $0 == selection.folioParent }) { tab in
                        Button {
                            if collapsed { collapsed = false }
                            else { selection = tab }
                        } label: {
                            VStack(spacing: 2) {
                                if appearance.bundle.document.app.icons["navigation." + tab.rawValue] != nil || appearance.bundle.document.app.icons["symbol." + tab.icon] != nil {
                                    ThemeIcon(systemName: tab.icon, role: "navigation." + tab.rawValue, selected: selection.folioParent == tab)
                                        .font(.system(size: 18)).frame(height: 20)
                                }
                                Text(tab.title)
                                    .font(.system(size: 13, weight: selection.folioParent == tab ? .semibold : .regular))
                            }
                                .frame(maxWidth: .infinity, minHeight: 46)
                                .background(selection.folioParent == tab ? appearance.palette.primary.opacity(0.12) : .clear, in: Capsule())
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(tab.title)
                        .accessibilityIdentifier("folio-nav-\(tab.rawValue)")
                        .accessibilityAddTraits(selection.folioParent == tab ? .isSelected : [])
                    }
                }
                .padding(5)
                .folioGlass(in: Capsule())
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("folioNavigation")
                .accessibilityLabel("四页导航")
                .accessibilityValue("第 \(selection.folioIndex + 1) 页，共 4 页")
                .accessibilityAdjustableAction { direction in
                    switch direction {
                    case .increment: selection = selection.folioNeighbor(by: 1)
                    case .decrement: selection = selection.folioNeighbor(by: -1)
                    @unknown default: break
                    }
                }

                Button { showMore.toggle() } label: {
                    ThemeIcon(systemName: "ellipsis").font(.system(size: 20))
                        .frame(width: 50, height: 56).contentShape(Circle())
                }
                .buttonStyle(.plain)
                .folioGlass(in: Capsule())
                .accessibilityLabel("更多入口")
                .accessibilityIdentifier("folioMore")
                .popover(isPresented: $showMore, attachmentAnchor: .rect(.bounds), arrowEdge: .bottom) {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("快捷入口").font(.caption).foregroundStyle(appearance.palette.muted).padding(.horizontal, 12)
                            ForEach(navigation.shortcuts) { tab in destinationButton(tab) }
                            Divider().padding(.vertical, 6)
                            Text("全部入口").font(.caption).foregroundStyle(appearance.palette.muted).padding(.horizontal, 12)
                            ForEach(navigation.quickAccessTabs.filter { !navigation.shortcuts.contains($0) }) { tab in destinationButton(tab) }
                        }.padding(12)
                    }.frame(width: 268, height: min(360, CGFloat(navigation.quickAccessTabs.count) * 48 + 92))
                        .background(ThemeSurface()).presentationCompactAdaptation(.popover)
                }
            }
            .foregroundStyle(appearance.palette.green)
            .padding(.horizontal, 20)
            .frame(maxWidth: 620)
            .frame(maxWidth: .infinity)
        }
    }

    private func destinationButton(_ tab: AppTab) -> some View {
        Button { showMore = false; selection = tab; collapsed = false } label: {
            HStack {
                ThemeLabel(tab.title, systemImage: tab.icon, role: "navigation." + tab.rawValue, selected: selection == tab)
                Spacer()
            }.font(.system(size: 15)).padding(.horizontal, 12).frame(minHeight: 48).contentShape(Rectangle())
        }.buttonStyle(.plain).foregroundStyle(appearance.palette.green)
            .accessibilityIdentifier("folio-shortcut-\(tab.rawValue)")
    }

    private func pageGesture(width: CGFloat, height: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 30).onEnded { value in
            let atNavigation = value.startLocation.y > height - 68
            guard atNavigation || roots.contains(selection) else { return }
            let horizontal = abs(value.translation.width)
            let vertical = abs(value.translation.height)
            if horizontal > 65, horizontal > vertical * 1.6 {
                // A source row's swipe and a child page's interactive back
                // gesture must not turn the entire application page.
                let atEdge = value.startLocation.x < 22 || value.startLocation.x > width - 22
                guard selection == .cover || atEdge || atNavigation else { return }
                selection = selection.folioNeighbor(by: value.translation.width < 0 ? 1 : -1)
            } else if vertical > 45, vertical > horizontal * 1.6,
                      navigation.autoCollapse, selection != .cover {
                collapsed = value.translation.height < 0
            }
        }
    }

}

private struct FolioPageTurn: Equatable {
    var from = 0
    var to = 0
    var direction: Double { to > from ? -1 : 1 }
}

/// Keep each SwiftUI stack alive, but attach only the visible controller. A
/// transparent ZStack leaves UIKit bars/sheets active; a TabView with all eight
/// destinations introduces an unwanted system More navigation controller.
private struct FolioPageContainer<Content: View>: UIViewControllerRepresentable {
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var demo: FeatureDemoStore
    @EnvironmentObject private var navigation: NavigationStore
    @EnvironmentObject private var toolbox: ToolboxStore
    @EnvironmentObject private var account: ShushanAccountStore
    var selection: AppTab
    @ViewBuilder var content: (AppTab) -> Content

    func makeUIViewController(context: Context) -> FolioPageController { FolioPageController() }
    func updateUIViewController(_ controller: FolioPageController, context: Context) {
        let environment = context.environment
        for tab in controller.cachedTabs where tab != selection {
            controller.update(tab, content: hostedContent(tab, environment: environment))
        }
        controller.update(selection, content: hostedContent(selection, environment: environment))
        controller.show(selection)
    }

    private func hostedContent(_ tab: AppTab, environment: EnvironmentValues) -> AnyView {
        AnyView(content(tab)
            .environmentObject(library).environmentObject(demo).environmentObject(navigation)
            .environmentObject(toolbox).environmentObject(account)
            .environment(\.themeAppearance, environment.themeAppearance)
            .environment(\.colorScheme, environment.colorScheme)
            .environment(\.dynamicTypeSize, environment.dynamicTypeSize)
            .environment(\.locale, environment.locale)
            .environment(\.layoutDirection, environment.layoutDirection)
            .environment(\.scenePhase, environment.scenePhase)
            .buttonStyle(ThemeButtonFeedbackStyle())
            .progressViewStyle(ThemeProgressStyle())
            .tint(environment.themeAppearance.palette.primary))
    }
}

private final class FolioPageController: UIViewController {
    private var pages: [AppTab: UIHostingController<AnyView>] = [:]
    private var active: AppTab?
    var cachedTabs: [AppTab] { Array(pages.keys) }

    override func viewDidLoad() { super.viewDidLoad(); view.backgroundColor = .clear }

    func update(_ tab: AppTab, content: AnyView) {
        if let page = pages[tab] { page.rootView = content }
        else {
            let page = UIHostingController(rootView: content)
            page.view.backgroundColor = .clear
            pages[tab] = page
        }
    }

    func show(_ tab: AppTab) {
        guard active != tab, let page = pages[tab] else { return }
        if let active, let previous = pages[active] {
            previous.willMove(toParent: nil)
            previous.view.removeFromSuperview()
            previous.removeFromParent()
        }
        active = tab
        addChild(page)
        page.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(page.view)
        NSLayoutConstraint.activate([
            page.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            page.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            page.view.topAnchor.constraint(equalTo: view.topAnchor),
            page.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        page.didMove(toParent: self)
    }
}

private struct FolioBarHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 64
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = nextValue() }
}

struct FolioGlassGroup<Content: View>: View {
    @ViewBuilder var content: () -> Content
    var body: some View {
        if #available(iOS 26.0, *) { GlassEffectContainer(spacing: 12) { content() } }
        else { content() }
    }
}

private struct FolioGlass<S: InsettableShape>: ViewModifier {
    @Environment(\.themeAppearance) private var appearance
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    var shape: S
    func body(content: Content) -> some View {
        if reduceTransparency {
            content.background(appearance.palette.background, in: shape)
                .overlay(shape.strokeBorder(appearance.palette.line, lineWidth: 1))
        } else if #available(iOS 26.0, *) {
            content.glassEffect(.regular.tint(appearance.palette.background.opacity(0.22)).interactive(), in: shape)
        } else {
            content.background(.regularMaterial, in: shape)
                .overlay(shape.strokeBorder(appearance.palette.line.opacity(0.6), lineWidth: 0.5))
        }
    }
}

extension View {
    func folioGlass<S: InsettableShape>(in shape: S) -> some View { modifier(FolioGlass(shape: shape)) }
}
