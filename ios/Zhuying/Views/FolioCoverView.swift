import SwiftUI

struct FolioCoverView: View {
    @Environment(\.themeAppearance) private var appearance
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @EnvironmentObject private var library: LibraryStore
    var onShelf: () -> Void
    var onSearch: () -> Void
    @State private var selectedID: String?
    @State private var image: UIImage?

    private var books: [Book] {
        var seen = Set<String>()
        return (library.history + library.shelf).filter { seen.insert($0.id).inserted }
    }
    private var book: Book? { books.first { $0.id == selectedID } ?? books.first }
    private var ink: Color {
        if image != nil || appearance.bundle.document.app.dark || ["indigo", "blue", "wine"].contains(book?.color ?? "") { return .white }
        return Color(hex: 0x23483C)
    }
    private var imageKey: String { "\(book?.id ?? "empty"):\(book?.cover?.digest ?? ""):\(library.onlineRevision)" }

    var body: some View {
        GeometryReader { geometry in
            let compact = verticalSizeClass == .compact
            let short = geometry.size.height < 650
            VStack(alignment: .leading, spacing: compact ? 10 : short ? 14 : 24) {
                HStack {
                    Text("竹 影").font(.system(size: 21, weight: .medium, design: .serif)).tracking(3)
                    Spacer()
                    Text(book == nil ? "从这一页开始" : "正在读 · \(String(format: "%03d", (books.firstIndex { $0.id == book?.id } ?? 0) + 1))")
                        .font(.system(size: 10)).tracking(2)
                }.frame(minHeight: 40)

                if compact {
                    HStack(alignment: .center, spacing: 28) {
                        title(compact: true)
                        Spacer(minLength: 0)
                        readingActions
                    }
                } else {
                    title(compact: false, short: short)
                    Spacer(minLength: 10)
                    if !short, !dynamicTypeSize.isAccessibilitySize, image == nil {
                        HStack {
                            Spacer()
                            Text(book.flatMap { $0.subtitle.isEmpty ? nil : $0.subtitle } ?? "风起时，总有故事越过山海。")
                                .font(.system(size: 14, design: .serif)).tracking(3).lineSpacing(8)
                                .frame(width: 110, alignment: .trailing).multilineTextAlignment(.trailing)
                        }.padding(.bottom, 20).accessibilityHidden(true)
                    }
                    readingActions
                }
                HStack(spacing: 4) {
                    ThemeLabel(book == nil ? "先收藏一本喜欢的书" : "掀开这一页", systemImage: "arrow.up")
                        .font(.system(size: 11)).lineLimit(1).minimumScaleFactor(0.75)
                    Spacer(minLength: 0)
                    HStack(spacing: 0) {
                      ForEach(Array(books.prefix(3).enumerated()), id: \.element.id) { index, item in
                        Button { selectedID = item.id } label: {
                            Text(String(format: "%02d", index + 1)).font(.system(size: 11, design: .monospaced))
                                .frame(width: 44, height: 44)
                                .background(book?.id == item.id ? Color.white.opacity(0.18) : .clear, in: Circle())
                                .contentShape(Circle())
                        }.buttonStyle(.plain).accessibilityLabel("封面换为\(item.title)")
                            .accessibilityAddTraits(book?.id == item.id ? .isSelected : [])
                            .accessibilityIdentifier("folio-cover-select-\(item.id)")
                      }
                      if books.count > 3 {
                        Menu {
                            ForEach(books) { item in Button(item.title) { selectedID = item.id } }
                        } label: { ThemeIcon(systemName: "ellipsis").frame(width: 44, height: 44) }
                            .accessibilityLabel("选择封面书籍").accessibilityIdentifier("folioChooseCover")
                      }
                    }
                }.foregroundStyle(.white.opacity(0.9))
            }
            .padding(.horizontal, 28).padding(.top, compact ? 8 : 12).padding(.bottom, 8)
            .frame(maxWidth: 760, maxHeight: .infinity, alignment: .topLeading)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            .foregroundStyle(ink)
            .contentShape(Rectangle())
            .simultaneousGesture(DragGesture(minimumDistance: 35).onEnded { value in
                guard value.translation.height < -75, abs(value.translation.height) > abs(value.translation.width) * 1.5 else { return }
                if let book { library.read(book) }
            })
        }
        .background { artwork.ignoresSafeArea() }
        .toolbar(.hidden, for: .navigationBar)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("folioCover")
        .task(id: imageKey) { await loadCover() }
        .onChange(of: library.history.first?.id) { _, id in selectedID = id }
    }

    private var artwork: some View {
        GeometryReader { geometry in
            ZStack {
                FolioIllustration(color: book?.color ?? "sage")
                if let background = appearance.bundle.document.app.backgrounds["cover.default"], let backgroundImage = appearance.image(background.path) {
                    Group {
                        if background.mode == "tile" { Image(uiImage: backgroundImage).resizable(resizingMode: .tile) }
                        else if background.mode == "fit" { Image(uiImage: backgroundImage).resizable().scaledToFit() }
                        else { Image(uiImage: backgroundImage).resizable().scaledToFill() }
                    }.frame(width: geometry.size.width, height: geometry.size.height).clipped().opacity(background.opacity)
                    appearance.palette.background.opacity(background.overlayOpacity)
                }
                if let image {
                    Image(uiImage: image).resizable().scaledToFill()
                    LinearGradient(colors: [.black.opacity(0.28), .clear, .black.opacity(0.7)], startPoint: .top, endPoint: .bottom)
                } else if appearance.bundle.document.app.dark {
                    Color.black.opacity(0.5)
                }
                if image == nil {
                    LinearGradient(stops: [.init(color: .clear, location: 0.5), .init(color: .black.opacity(0.32), location: 1)], startPoint: .top, endPoint: .bottom)
                }
            }.frame(width: geometry.size.width, height: geometry.size.height).clipped()
                .accessibilityHidden(true)
                .overlay {
                    Rectangle().fill(.clear).contentShape(Rectangle())
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(book.map { "\($0.title)封面" } ?? "竹影封面插画")
                        .accessibilityAddTraits(.isImage)
                        .accessibilityIdentifier("folioCoverArtwork")
                }
        }
        .allowsHitTesting(false)
    }

    private func title(compact: Bool, short: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: compact ? 12 : 20) {
            if image == nil {
                Text(book?.title ?? "故事，\n待你翻开。")
                    .font(.system(size: compact ? 43 : short ? 54 : 68, weight: .regular, design: .serif))
                    .tracking(3).lineSpacing(10).lineLimit(compact ? 2 : 3).minimumScaleFactor(0.48)
                    .frame(maxWidth: compact ? 360 : 285, alignment: .leading)
                    .accessibilityIdentifier("folioCoverTitle")
                if let book {
                    Text("\(book.author) 著").font(.system(size: 13, design: .serif)).tracking(4)
                        .foregroundStyle(ink.opacity(0.8))
                }
            } else {
                Spacer(minLength: 20)
            }
        }.layoutPriority(1)
    }

    private var readingActions: some View {
        HStack(alignment: .bottom, spacing: 16) {
            VStack(alignment: .leading, spacing: 9) {
                if let book {
                    if image != nil { Text(book.title).font(.system(size: 27, weight: .medium, design: .serif)).lineLimit(2).accessibilityIdentifier("folioCoverTitle") }
                    Text(book.chapterTitle(library.progress[book.id]?.chapter ?? 0))
                        .font(.system(size: 12)).lineLimit(2).accessibilityIdentifier("folioCoverChapter")
                    Text(library.progress[book.id] == nil ? "尚未开始" : "上次读到 \(library.percent(book))%")
                        .font(.system(size: 11)).foregroundStyle(.white.opacity(0.85)).accessibilityIdentifier("folioCoverProgress")
                } else {
                    Text("你的私人阅读角落").font(.system(size: 15, design: .serif))
                    Button("搜索好书", action: onSearch).font(.system(size: 12)).frame(minHeight: 44)
                        .accessibilityIdentifier("folioEmptySearch")
                }
            }.frame(maxWidth: .infinity, alignment: .leading).foregroundStyle(.white)
            Button {
                if let book { library.read(book) } else { onShelf() }
            } label: {
                Text(book == nil ? "选书" : "开读").font(.system(size: 19, design: .serif))
                    .frame(width: 66, height: 66).foregroundStyle(appearance.palette.green)
                    .folioGlass(in: Circle())
            }.buttonStyle(.plain).accessibilityIdentifier("folioOpenBook")
                .accessibilityLabel(book.map { "开始或继续阅读\($0.title)" } ?? "去书架选书")
        }
    }

    @MainActor private func loadCover() async {
        image = nil
        guard let book else { return }
        do {
            let bytes: Data
            if let reference = book.cover {
                let url = try await library.mediaURL(reference)
                bytes = try await Task.detached { try Data(contentsOf: url) }.value
            } else if let record = library.remoteMetadata(book.id), record.coverURL != nil {
                let (request, transport) = try library.sourceCoverRequest(record)
                bytes = try await SourceCoverLoader.load(request, transport: transport)
            } else { return }
            try Task.checkCancellation()
            image = UIImage(data: bytes)
        } catch { /* Keep the original local artwork when a cover is unavailable. */ }
    }
}

/// The same original illustrations used in the approved concept, bundled
/// locally. No placeholder book is inserted into a real library.
struct FolioIllustration: View {
    var color: String
    private var asset: String {
        switch color {
        case "indigo", "blue": "FolioStars"
        case "peach", "sand", "wine": "FolioCity"
        default: "FolioLandscape"
        }
    }
    var body: some View {
        GeometryReader { geometry in
            Image(asset).resizable().scaledToFill()
                .frame(width: geometry.size.width, height: geometry.size.height).clipped()
                .overlay { if color == "wine" { Color(hex: 0x3F2622).opacity(0.5) } }
        }.accessibilityHidden(true).allowsHitTesting(false)
    }
}
