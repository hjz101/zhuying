import SwiftUI

@main
struct ZhuyingApp: App {
    @StateObject private var library: LibraryStore
    @StateObject private var featureDemo: FeatureDemoStore
    @StateObject private var navigation: NavigationStore
    @StateObject private var toolbox: ToolboxStore
    @StateObject private var shushan: ShushanAccountStore
    private let launchError: String?

    init() {
        #if DEBUG
        _ = NativePerformanceValidation.processStarted
        #endif
        try? BrowserDownloadFiles.discardAbandoned()
        let environment = AppEnvironment()
        let defaults = environment.defaults()
        let credentialService = environment.isUITesting ? "com.zhuying.shushan.ui-tests" : "com.zhuying.shushan.\(environment.mode.rawValue)"
        _shushan = StateObject(wrappedValue: ShushanAccountStore(defaults:environment.isLiveValidation ? BrandCompatibility.defaults(domain:"com.zhuying.production") : defaults,client:ShushanClient(transport:ProfiledAccountTransport(profiles:SourceNetworkProfiles(defaults:defaults))),vault:ShushanKeychain(service:credentialService)))
        _featureDemo = StateObject(wrappedValue: FeatureDemoStore(defaults: defaults, seedDemoData: environment.isDemo))
        ReadingFontLibrary.shared.useManagedStorage(!environment.isDemo)
        ReadingFontLibrary.shared.reload(reset: environment.resetsTestState)
        _navigation = StateObject(wrappedValue: NavigationStore(defaults: defaults))
        _toolbox = StateObject(wrappedValue: ToolboxStore(defaults: defaults))
        do {
            let books = environment.isDemo ? try Book.load() : []
            let manager = FileManager.default
            let testing = environment.isUITesting
            let archive = manager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
                .appendingPathComponent(environment.importsComponent).appendingPathComponent("books.json")
            let databaseDirectory = manager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
                .appendingPathComponent(environment.databaseComponent)
            if environment.resetsTestState { try? manager.removeItem(at: archive) }
            if environment.resetsTestState { try? manager.removeItem(at: databaseDirectory) }
            let workspace = LibraryWorkspace(root: databaseDirectory, legacyFonts: ReadingFontLibrary.shared.directory)
            if !environment.isDemo { ReadingFontLibrary.shared.useDirectory(try workspace.fontDirectory()) }
            if testing && ProcessInfo.processInfo.arguments.contains("--import-fixtures") {
                let documents = manager.urls(for: .documentDirectory, in: .userDomainMask)[0]
                try manager.createDirectory(at: documents, withIntermediateDirectories: true)
                let text = "第一章 来信\n这是从系统文件选择器导入的真实正文。\n第二章 回声\n山谷里的回声来自远方。" + (environment.isDemo ? "" : "\n第三章 远山\n远山之下的真实正文，来自同一个本地文件。")
                try Data(text.utf8)
                    .write(to: documents.appendingPathComponent("导入测试.txt"))
                try Data("unsupported".utf8).write(to: documents.appendingPathComponent("不支持的格式.epub"))
            }
            if testing && !environment.isDemo && environment.resetsTestState && ProcessInfo.processInfo.arguments.contains("--legacy-library-fixtures") {
                let narrationFixture = ProcessInfo.processInfo.arguments.contains("--narration-fixture")
                let prose = "第一章 旧信\n保留的第一章正文。\n第二章 重逢\n升级前已经读到的真实段落。" + (narrationFixture ? String(repeating: "\n山间的读者看见远处的灯光，沿着小路走向竹林。这里的正文用于验证朗读时手动翻页和悬浮播放器。", count: 100) : "")
                let book = try BookImporter.prepare(data: Data(prose.utf8), name: "迁移测试.txt").book
                try manager.createDirectory(at: archive.deletingLastPathComponent(), withIntermediateDirectories: true)
                try JSONEncoder().encode([book]).write(to: archive, options: .atomic)
                let snapshot = LibrarySnapshot(favorites: [book.id], progress: [book.id: .init(chapter: 1, paragraph: 0, updatedAt: Date(), characterOffset: 3)],
                                               settings: .init(fontSize: 24, lineSpacing: 16, theme: .dark, mode: narrationFixture ? .paged : .scroll), sort: .title, hasSeenReadingGuide: true, shelfLayout: "list", importedGroups: [book.id: "升级前分组"])
                defaults.set(try JSONEncoder().encode(snapshot), forKey: LibraryStore.storageKey)
            }
            if testing && !environment.isDemo && ProcessInfo.processInfo.arguments.contains("--corrupt-migrated-legacy-fixtures") {
                try Data("corrupt old archive".utf8).write(to: archive, options: .atomic)
                defaults.set(Data("corrupt old snapshot".utf8), forKey: LibraryStore.storageKey)
            }
            if testing && ProcessInfo.processInfo.arguments.contains("--theme-fixtures") {
                let documents = manager.urls(for: .documentDirectory, in: .userDomainMask)[0]
                try manager.createDirectory(at: documents, withIntermediateDirectories: true)
                try ThemeStyleSamples.importData.write(to: documents.appendingPathComponent("阅读套装.json"))
            }
            var rejectFirstOpen = testing && ProcessInfo.processInfo.arguments.contains("--storage-retry-fixture")
            #if DEBUG
            if testing && environment.resetsTestState && ProcessInfo.processInfo.arguments.contains("--native-source-fixtures") {
                let source = DemoSource(id: "shushan", name: "用户配置测试源", detail: "原创测试配置", url: "https://native.fixture.test")
                defaults.set(try JSONEncoder().encode([source]), forKey: "zhuying.production.sources.v1")
            }
            if testing && ProcessInfo.processInfo.arguments.contains("--source-diagnostic-fixtures") {
                try SourceDiagnosticDevelopmentFixtures.write(to: manager.urls(for: .documentDirectory, in: .userDomainMask)[0])
            }
            if testing && ProcessInfo.processInfo.arguments.contains("--legado-fixtures") {
                try LegadoDevelopmentFixtures.write(to: manager.urls(for: .documentDirectory, in: .userDomainMask)[0])
            }
            if testing && ProcessInfo.processInfo.arguments.contains("--global-theme-fixtures") {
                try GlobalThemeFixtures.write(to: manager.urls(for: .documentDirectory, in: .userDomainMask)[0])
            }
            if testing && ProcessInfo.processInfo.arguments.contains("--media-fixtures") {
                try MediaDevelopmentFixtures.write(to:manager.urls(for:.documentDirectory,in:.userDomainMask)[0])
            }
            if testing && ProcessInfo.processInfo.arguments.contains("--source-package-fixtures") {
                let documents = manager.urls(for:.documentDirectory,in:.userDomainMask)[0]
                try manager.createDirectory(at:documents,withIntermediateDirectories:true)
                let endpoints = try JSONSerialization.jsonObject(with:JSONEncoder().encode(NativeSourceRules.example))
                let source = DemoSource(id:"original-source-fixture",name:"原创 JSON 书源",detail:"测试配置，不替代真实来源验收",url:"https://fixture-source.invalid",configuration:try JSONSerialization.data(withJSONObject:["adapter":"json-v1","endpoints":endpoints]))
                try SourcePackages.export([source]).write(to:documents.appendingPathComponent("原创书源测试.json"))
            }
            #endif
            let cacheRoot = manager.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent(environment.databaseComponent + "/RecentChapters")
            if environment.resetsTestState { try? manager.removeItem(at: cacheRoot) }
            let online = environment.isDemo ? nil : OnlineReadingService(cache: try RecentChapterCache(directory: cacheRoot), downloads: try? OfflineDownloadStore(directory: databaseDirectory.appendingPathComponent("OfflineDownloads")))
            _library = StateObject(wrappedValue: LibraryStore(books: books, defaults: defaults, importsURL: archive, seedDemoData: environment.isDemo,
                productionFactory: environment.isDemo ? nil : {
                    if rejectFirstOpen { rejectFirstOpen = false; throw CocoaError(.fileWriteNoPermission) }
                    return try ProductionLibraryPersistence(directory: workspace.databaseDirectory())
                }, onlineService: online, workspace: environment.isDemo ? nil : workspace))
            launchError = nil
        } catch {
            _library = StateObject(wrappedValue: LibraryStore(books: [], defaults: defaults, seedDemoData: environment.isDemo))
            launchError = "书库加载失败，请保留本地数据后重试。"
        }
        let themesDirectory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(environment.databaseComponent).appendingPathComponent("GlobalThemes")
        GlobalThemeStore.shared.configure(directory: themesDirectory, reset: environment.resetsTestState)
    }

    var body: some Scene {
        WindowGroup {
            if let launchError {
                ThemeUnavailableView("暂时无法打开书库", systemImage: "books.vertical", description: Text(launchError))
            } else {
                RootView().environmentObject(library).environmentObject(featureDemo).environmentObject(navigation).environmentObject(toolbox).environmentObject(shushan)
            }
        }
    }
}

struct RootView: View {
    @ObservedObject private var globalTheme = GlobalThemeStore.shared
    @EnvironmentObject private var store: LibraryStore
    @EnvironmentObject private var demo: FeatureDemoStore
    @EnvironmentObject private var navigation: NavigationStore
    @EnvironmentObject private var shushan: ShushanAccountStore
    @Environment(\.scenePhase) private var scenePhase
    @State private var selectedTab = AppTab.shelf
    @State private var showPlayer = false
    @State private var sharedImport: ShareImportRequest?

    private var bootstrappedNavigation: some View {
        navigationTabs
        .legadoInteractionPresenter()
        .allowsHitTesting(store.loadState == .ready)
        .overlay {
            if store.loadState != .ready {
                ZStack {
                    AppThemePalette(appearance: globalTheme.active.document.app).background.ignoresSafeArea()
                    if store.loadState == .loading { ProgressView("正在打开书库") }
                    else {
                        ContentUnavailableView {
                            ThemeLabel("暂时无法打开书库", systemImage: "books.vertical")
                        } description: { Text("原有记录和文件已保留，请重试。") }
                        actions: { Button("重试") { Task { await store.bootstrapProductionIfNeeded() } } }
                    }
                }
            }
        }
        .task {
            await store.bootstrapProductionIfNeeded(prepareAppearance: {
                let fonts = ReadingFontLibrary.shared
                if let workspace = store.workspace { fonts.useDirectory(try workspace.fontDirectory()) }
                let original = try fonts.prepareManagedStorage()
                return .init(fallbackThemeLibrary: demo.themeSnapshot, originalFontManifest: original,
                             fontHashes: fonts.recordedHashes, warnings: fonts.message.map { [$0] } ?? [])
            })
            #if DEBUG
            if !store.isDemo && ProcessInfo.processInfo.arguments.contains("--ui-testing") && ProcessInfo.processInfo.arguments.contains("--narration-fixtures") && store.books.isEmpty {
                let prose = "第一章 星光\n" + String(repeating:"这是一段原创朗读测试正文，读者在山间看见星光。\n",count:80) + "第二章 回声\n回声来自远方。"
                if let prepared = try? BookImporter.prepare(data:Data(prose.utf8),name:"原创朗读测试.txt") { _ = try? await store.importBookDurably(prepared.book); store.completeReadingGuide() }
            }
            if let input = try? LegadoLiveSourceProbe.Input.parse(ProcessInfo.processInfo.arguments) {
                let directory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("DevelopmentValidation")
                try? await LegadoLiveSourceProbe.run(library: store, input: input, outputDirectory: directory)
            }
            if !store.isDemo && ProcessInfo.processInfo.arguments.contains("--validate-live-library") { try? await LiveLibraryValidation.run(credential:shushan.credentialForRequests,restart:ProcessInfo.processInfo.arguments.contains("--live-library-restart")) }
            if !store.isDemo && ProcessInfo.processInfo.arguments.contains("--validate-network-browser") { try? await NetworkBrowserValidation.run() }
            if !store.isDemo && ProcessInfo.processInfo.arguments.contains("--validate-native-narration") { try? await NativeNarrationValidation.run() }
            if !store.isDemo && ProcessInfo.processInfo.arguments.contains("--validate-source-comments") { try? await SourceCommentValidation.run(credential:shushan.credentialForRequests) }
            if !store.isDemo && ProcessInfo.processInfo.arguments.contains("--measure-native-performance") {
                let readyMS = (ProcessInfo.processInfo.systemUptime - NativePerformanceValidation.processStarted) * 1000
                try? NativePerformanceValidation.writeReport(readyMS: readyMS)
            }
            if !store.isDemo && ProcessInfo.processInfo.arguments.contains("--validate-step-zero-source") {
                try? await SourceFeasibilityValidation.runDevelopmentProbe(credential: shushan.credentialForRequests)
            }
            #endif
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(5)) } catch { break }
                store.readingHeartbeat()
                if !store.isDemo && scenePhase == .active { store.cloudSync.tick() }
            }
        }
    }
    private var observedContent: some View {
        bootstrappedNavigation
        .onChange(of: store.loadState) { _, state in if state == .ready { globalTheme.attach(store); demo.connectReader(store); demo.updateShushanAccount(shushan.credential, host: shushan.hostText); configureSource() } }
        .onChange(of: store.sources) { _, _ in configureSource() }
        .onReceive(NotificationCenter.default.publisher(for:.contentProcessingChanged)) { _ in if !store.isDemo { store.audio.stop() } }
        .onReceive(NotificationCenter.default.publisher(for:.sourceBrowserSessionsChanged)) { _ in configureSource() }
        .onReceive(NotificationCenter.default.publisher(for:.legadoLoginActionCompleted)) { _ in configureSource() }
        .onReceive(NotificationCenter.default.publisher(for:.remoteBackendChanged)) { _ in configureSource() }
        .onReceive(NotificationCenter.default.publisher(for:.sourceNetworkChanged)) { _ in configureSource() }
        .onChange(of: scenePhase) { _, phase in if phase == .background { Task { await store.onlineService?.downloads?.pauseForBackground(); await store.saveBeforeSuspending() } } }
        .onChange(of: scenePhase) { _, phase in if phase == .active { Task { await store.onlineService?.downloads?.returnToForeground() } } }
        .onChange(of: store.reader?.id) { _, id in if id == nil { Task { await store.flushPendingWrites() } } }
        .onAppear { demo.connectReader(store); globalTheme.attach(store) }
        .onReceive(shushan.$credential) { demo.updateShushanAccount($0, host: shushan.hostText); configureSource() }
        .onChange(of: shushan.expired) { _, _ in configureSource() }
        .tint(Color(hex: globalTheme.active.document.app.colors["action.primary.background"].flatMap(GlobalThemePackage.hex) ?? 0x354F40))
    }
    private var presentedContent: some View {
        observedContent
        .onOpenURL { url in
            do { let request = try ShareImportRequest.parse(url); if sharedImport?.id != request.id { sharedImport = request } }
            catch { store.storageMessage = error.localizedDescription }
        }
        .sheet(item:$sharedImport) { request in NavigationStack { ShareImportView(request:request).toolbar { ToolbarItem(placement:.topBarTrailing) { Button("完成") { sharedImport = nil } } } } }
        .onReceive(NotificationCenter.default.publisher(for: .showImportedShelf)) { _ in selectedTab = .shelf }
        .onChange(of: navigation.visibleTabs) { _, _ in selectedTab = navigation.validSelection(selectedTab) }
        .sheet(isPresented: $showPlayer) {
            NavigationStack { FeatureDemoView(feature: FeatureCatalog.feature("backgroundAudio"))
                .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("完成") { showPlayer = false } } } }
        }
        .fullScreenCover(item: $store.reader) { session in
            if session.book.media != nil { ProductionMediaReader(book:session.book, closeLabel:readerCloseLabel).id(session.id).environmentObject(store) }
            else { ReaderView(book: session.book, initialChapter: session.chapter, resume: session.resume, startingAnchor: session.anchor, repository: store.chapterRepository(for: session.book), closeLabel: readerCloseLabel).id(session.id).environmentObject(store) }
        }
        .alert("本地记录提示", isPresented: Binding(get: { store.storageMessage != nil }, set: { if !$0 { store.storageMessage = nil } })) {
            if !store.isDemo { Button("重试") { Task { await store.retryStorage() } } }
            Button("知道了") { store.storageMessage = nil }
        } message: { Text(store.storageMessage ?? "") }
    }
    var body: some View {
        presentedContent
        .background(ThemeSurface().ignoresSafeArea())
        .environment(\.themeAppearance, .init(bundle: globalTheme.active))
        .buttonStyle(ThemeButtonFeedbackStyle())
        .progressViewStyle(ThemeProgressStyle())
        .preferredColorScheme(globalTheme.active.document.app.dark ? .dark : .light)
    }
    private var readerCloseLabel: String {
        switch selectedTab {
        case .shelf: "返回书架"
        case .footprints: "返回足迹"
        case .discover: "返回发现"
        case .sources: "返回书源"
        case .tools: "返回工具"
        case .profile: "返回我的"
        case .search: "返回搜索"
        }
    }
    private func configureSource() {
        Task {
            await store.onlineService?.setAuthenticationHandler(sourceID: "shushan") { @MainActor in shushan.markExpired() }
            await store.configureOnline(credential: shushan.credentialForRequests, expired: shushan.expired)
            if shushan.expired, let index = demo.sources.firstIndex(where: { $0.id == "shushan" }), demo.sources[index].loginStatus != .expired {
                demo.sources[index].loginStatus = .expired
            }
        }
    }
    @ViewBuilder private var navigationTabs: some View {
        if #available(iOS 26.0, *) {
            modernTabs.tabBarMinimizeBehavior(navigation.autoCollapse ? .onScrollDown : .never)
        } else if #available(iOS 18.0, *) {
            modernTabs
        } else {
            TabView(selection: $selectedTab) {
                ForEach(navigation.visibleTabs + [.search]) { tab in
                    tabPage(tab).tabItem { ThemeLabel(tab.title, systemImage: tab.icon, role: "navigation." + tab.rawValue, selected: selectedTab == tab) }.tag(tab)
                }
            }
        }
    }
    @available(iOS 18.0, *)
    private var modernTabs: some View {
        TabView(selection: $selectedTab) {
            ForEach(navigation.visibleTabs) { tab in
                Tab(value: tab) { tabPage(tab) } label: { ThemeLabel(tab.title, systemImage: tab.icon, role: "navigation." + tab.rawValue, selected: selectedTab == tab) }
            }
            Tab(value: AppTab.search, role: .search) { tabPage(.search) } label: { ThemeLabel("搜索", systemImage: "magnifyingglass", role: "navigation.search", selected: selectedTab == .search) }
        }
    }
    private func tabPage(_ tab: AppTab) -> some View {
        NavigationStack {
            switch tab {
            case .shelf: ShelfView(onDiscover: { selectedTab = .search })
            case .footprints: FootprintsView()
            case .discover: DiscoverView()
            case .sources: FeatureHubView(sourceOnly: true)
            case .tools: FeatureHubView()
            case .profile: ProfileView(onShelf: { selectedTab = .shelf })
            case .search: DiscoverView(searchEntry: true)
            }
        }.background(ThemeSurface().ignoresSafeArea())
            .background(ThemeNavigationAppearance().frame(width: 0, height: 0))
            .toolbarBackground(AppThemePalette(appearance: globalTheme.active.document.app).background, for: .tabBar)
            .toolbarBackground(.visible, for: .tabBar)
            .toolbarColorScheme(globalTheme.active.document.app.dark ? .dark : .light, for: .tabBar)
            .safeAreaInset(edge: .bottom, spacing: 0) { miniPlayer }
    }
    @ViewBuilder private var miniPlayer: some View {
            if !store.isDemo && store.reader == nil { ProductionMiniPlayer(audio:store.audio,open:{showPlayer = true}) }
            if store.isDemo && demo.playerVisible {
                HStack(spacing: 15) {
                    Button { showPlayer = true } label: { ThemeLabel("长风渡山海 · 演示朗读", systemImage: "waveform").font(.system(size: 11)).frame(maxWidth: .infinity, alignment: .leading) }
                    Button { demo.isPlaying.toggle() } label: { ThemeIcon(systemName: demo.isPlaying ? "pause.fill" : "play.fill").frame(width: 40, height: 40) }.accessibilityLabel("切换演示朗读")
                    Button { demo.playerVisible = false; demo.isPlaying = false } label: { ThemeIcon(systemName: "xmark").frame(width: 36, height: 40) }.accessibilityLabel("关闭演示播放器")
                }.foregroundStyle(AppThemePalette(appearance: globalTheme.active.document.app).green).padding(.horizontal, 17).background(.regularMaterial)
            }
    }

}
