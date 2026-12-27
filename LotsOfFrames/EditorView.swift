import SwiftUI
import PhotosUI
import Photos

struct EditorView: View {
    @StateObject private var studio: Studio
    @Environment(\.dismiss) private var dismiss
    @State private var projectTitle: String
    @State private var copying = false
    private let canCopy: Bool
    private let closeProject: (() -> Void)?
    init(project: CollageProject? = nil, closeProject: (() -> Void)? = nil) {
        self.closeProject = closeProject
        _studio = StateObject(wrappedValue: Studio(project: project))
        _projectTitle = State(initialValue: project?.name ?? "My collage")
        canCopy = project != nil
    }
    #if targetEnvironment(macCatalyst)
    init(studio: Studio, title: String) {
        _studio = StateObject(wrappedValue: studio)
        _projectTitle = State(initialValue: title)
        canCopy = false
        closeProject = nil
    }
    #endif
    @Environment(\.scenePhase) private var scenePhase
    @State private var photoItems: [PhotosPickerItem] = []
    @State private var choosingFramePhoto = false
    @State private var framePhotoItem: PhotosPickerItem?
    @State private var framePhotoTarget: UUID?
    @State private var sheet: Panel?
    @State private var importing = false
    @State private var exporting = false
    @State private var share: ShareFile?
    @State private var sharedExportURL: URL?
    @State private var pendingText: CollageLayer?
    @State private var editingLayerID: UUID?
    @State private var multipleSelection: Set<UUID> = []
    @AppStorage("showCanvasGrid") private var showCanvasGrid = false
    @State private var fullScreenCanvas = false
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var showPositionSliders = false
    @State private var reset = false
    @State private var namingTemplate = false
    @State private var templateName = ""
    @AppStorage("exportJPEG") private var exportJPEG = false
    /// Set when an export was requested while frames are still empty; true means Save to Photos.
    @State private var emptyFrameExport: Bool?
    enum Panel: String, Identifiable { case add, export, background, canvas, decorations, selection, layers, templates, objects, homeGuide; var id: String { rawValue } }
    private func title(for panel: Panel) -> String {
        switch panel {
        case .add: "Add to canvas"
        case .export: "Export"
        case .decorations: "Photo decorations"
        case .homeGuide: "Home Screen screenshot"
        case .canvas: "Canvas size"
        case .background: "Backgrounds"
        case .layers: "Arrange"
        case .templates: "Templates"
        case .objects: "Add stickers"
        case .selection: pendingText == nil ? "Edit layer" : "Add text"
        }
    }
    struct ShareFile: Identifiable { let id = UUID(); let url: URL }
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                #if targetEnvironment(macCatalyst)
                desktopWorkspace
                #else
                if !fullScreenCanvas { header }
                workspace
                if fullScreenCanvas {
                    if studio.selected != nil { selectionControls.padding(.horizontal, 20).padding(.vertical, 8).background(.white) }
                } else { controls }
                #endif
            }
            .disabled(copying)
            .overlay { if copying { ProgressView("Creating copy…").padding().background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12)) } }
            .accessibilityHidden(sheet != nil)
            .background(StudioDesign.workspace.ignoresSafeArea())
            .preferredColorScheme(.light)
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: Binding(get: { sheet != nil }, set: { if !$0 { sheet = nil } })) {
                NavigationStack {
                    if let panel = sheet {
                    Group {
                        switch panel {
                        case .homeGuide: HomeGuideEditor(collage:$studio.collage) { guide in
                            studio.replaceCanvas { $0.applyHomeGuide(guide) }
                        }
                        case .add: addPanel
                        case .export: exportPanel
                        case .background:
                            BackgroundSession(draft: studio.collage, cancel: { sheet = nil }) { draft in
                                studio.replaceCanvas { $0 = draft }
                                sheet = nil
                            }
                        case .canvas: canvasPanel
                        case .decorations:
                            List {
                                PhotoDecorationList(selection: Binding(get: {
                                    studio.collage.layers.first(where: { $0.id == studio.selected })?.photoAccent
                                }, set: { setSelectedAccent($0) }), color: (studio.collage.layers.first(where: { $0.id == studio.selected })?.accentColor ?? .peach).color)
                            }
                        case .selection: selectionPanel
                        case .layers: layersPanel
                        case .templates: templatesPanel
                        case .objects: ObjectLibrary { layer in
                            studio.collage.layers.append(layer); studio.selected = layer.id; sheet = nil
                        }
                        }
                    }
                    .navigationTitle(title(for: panel))
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar { if panel != .selection && panel != .background { ToolbarItem(placement: .confirmationAction) { Button("Done") { sheet = nil } } } }
                    }
                }
                #if targetEnvironment(macCatalyst)
                .desktopSheet(width: sheet == .selection || sheet == .templates || sheet == .background ? 980 : 760, height: sheet == .export ? 550 : 710)
                #else
                .presentationDetents([.large]).presentationDragIndicator(.visible)
                #endif
            }
            .photosPicker(isPresented: $choosingFramePhoto, selection: $framePhotoItem, matching: .images)
            .onChange(of: framePhotoItem) { _, item in
                guard let item, let id = framePhotoTarget else { return }
                Task { @MainActor in
                    importing = true
                    defer { importing = false; framePhotoItem = nil }
                    do {
                        let data = try await imageData(item)
                        guard let index = studio.collage.layers.firstIndex(where: { $0.id == id }) else { return }
                        studio.collage.layers[index].photo = data
                    } catch { studio.message = error.localizedDescription }
                }
            }
            .sheet(item: $share, onDismiss: removeExportedFiles) { ActivitySheet(url: $0.url) }
            .alert(emptyFrameTitle, isPresented: Binding(get: { emptyFrameExport != nil }, set: { if !$0 { emptyFrameExport = nil } })) {
                Button("Export without empty frames") {
                    if let saveToPhotos = emptyFrameExport { export(saveToPhotos: saveToPhotos, skipEmptyFrames: true) }
                    emptyFrameExport = nil
                }
                Button("Cancel", role: .cancel) {
                    emptyFrameExport = nil
                    #if targetEnvironment(macCatalyst)
                    toFinder = false
                    #endif
                }
            } message: { Text("Empty frames are left out of the exported image. Your project keeps them so you can fill them later.") }
            .alert("LotsOfFrames", isPresented: Binding(get: { studio.message != nil }, set: { if !$0 { studio.message = nil } })) {
                Button("OK") { studio.message = nil }
            } message: { Text(studio.message ?? "") }
            .onChange(of: pendingText) { _, value in
                if let value { editingLayerID = value.id; sheet = .selection }
            }
            .onChange(of: photoItems) { _, items in
                guard !items.isEmpty else { return }
                sheet = nil
                Task { await importPhotos(items) }
            }
            .onChange(of: studio.collage) { _, _ in
                multipleSelection.formIntersection(Set(studio.collage.layers.map(\.id)))
                studio.scheduleSave()
            }
            .onChange(of: studio.selected) { _, id in
                if let id, multipleSelection.contains(id) { return }; multipleSelection = []
            }
            .onDisappear { Task { await studio.saveAsync(final: true) } }
            #if targetEnvironment(macCatalyst)
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.willTerminateNotification)) { _ in
                studio.save(final: true)
            }
            #endif
            .onChange(of: scenePhase) { _, phase in
                if phase == .background {
                    let token = UIApplication.shared.beginBackgroundTask(withName: "Save collage")
                    Task {
                        await studio.saveAsync(final: true)
                        if token != .invalid { UIApplication.shared.endBackgroundTask(token) }
                    }
                }
            }
        }
    }
    #if targetEnvironment(macCatalyst)
    @State private var choosingFiles = false
    @State private var choosingReplacement = false
    @State private var saveImage = false
    @State private var toFinder = false
    @State private var fileImage: DesktopImage?
    @State private var dropTarget = false

    @State private var zoom = 1.0
    @State private var showLayers = true
    @State private var showInspector = true
    @State private var layerSearch = ""
    @FocusState private var searchingLayers: Bool
    @State private var isSaving = false
    @State private var hoverLayer: UUID?
    @State private var dragDestination: UUID?
    @FocusState private var editingNumber: String?

    private var desktopWorkspace: some View {
        VStack(spacing: 0) {
            desktopToolbar
            Divider()
            GeometryReader { geometry in
                HStack(spacing: 0) {
                    if !fullScreenCanvas && showLayers {
                        layerBrowser.frame(width: min(285, max(218, geometry.size.width * 0.20)))
                        Divider()
                    }
                    desktopCanvas
                    if !fullScreenCanvas && showInspector {
                        Divider()
                        inspector.frame(width: min(318, max(276, geometry.size.width * 0.225)))
                    }
                }
            }
            Divider()
            desktopStatus
        }
        .foregroundStyle(Desk.ink)
        .background(.white)
        .onChange(of: studio.collage.format) { _, _ in zoom = 1 }
        .background {
            Button("Delete selected") {
                if multipleSelection.count > 1 { deleteMultiple() } else { studio.deleteSelected() }
            }.keyboardShortcut(.delete, modifiers: []).disabled(studio.selected == nil || sheet != nil || searchingLayers || editingNumber != nil).opacity(0)
        }
        .fileImporter(isPresented: $choosingFiles, allowedContentTypes: [.image], allowsMultipleSelection: true) { result in
            Task {
                do {
                    let urls = try result.get()
                    await importFiles([], urls: urls)
                } catch { studio.message = error.localizedDescription }
            }
        }
        .fileImporter(isPresented: $choosingReplacement, allowedContentTypes: [.image]) { result in
            guard let id = studio.selected else { return }
            Task {
                importing = true
                defer { importing = false }
                do {
                    let url = try result.get()
                    let read = url.startAccessingSecurityScopedResource()
                    defer { if read { url.stopAccessingSecurityScopedResource() } }
                    let data = try await Task.detached { try Data(contentsOf: url) }.value
                    let image = try await ImagePipeline.load(data)
                    if let i = studio.collage.layers.firstIndex(where: { $0.id == id }) {
                        studio.performEdit { collage in
                            let ratio = collage.layers[i].crop?.fixedRatio
                            collage.layers[i].photo = image
                            collage.layers[i].crop = PhotoCrop()
                            collage.layers[i].crop?.fixedRatio = ratio
                        }
                    }
                } catch { studio.message = error.localizedDescription }
            }
        }
        .fileExporter(isPresented: $saveImage, document: fileImage, contentType: exportJPEG ? .jpeg : .png,
                      defaultFilename: projectTitle) { result in
            if case .failure(let error) = result { studio.message = error.localizedDescription }
            fileImage = nil
        }
    }

    private var desktopToolbar: some View {
        HStack(spacing: 5) {
            Button {
                isSaving = true
                Task {
                    if await studio.saveAsync(final: true) {
                        if let closeProject { closeProject() } else { dismiss() }
                    }
                    isSaving = false
                }
            } label: { Label("Projects", systemImage: "chevron.left") }
                .disabled(importing || exporting || isSaving).help("Save and return to Projects")
            toolbarDivider
            Text(projectTitle).font(.system(size: 16, weight: .semibold)).lineLimit(1).truncationMode(.middle)
                .frame(minWidth: 48, maxWidth: 215, alignment: .leading).help(projectTitle)
            Spacer(minLength: 0)
            ViewThatFits(in: .horizontal) {
                insertTools.fixedSize()
                insertTools.labelStyle(.iconOnly).fixedSize()
            }
            Spacer(minLength: 0)
            Button { studio.undo() } label: { Image(systemName: "arrow.uturn.backward") }
                .disabled(studio.undoHistory.isEmpty).keyboardShortcut("z").help("Undo  ⌘Z")
            Button { studio.redo() } label: { Image(systemName: "arrow.uturn.forward") }
                .disabled(studio.redoHistory.isEmpty).keyboardShortcut("z", modifiers: [.command, .shift]).help("Redo  ⇧⌘Z")
            toolbarDivider
            Button { sheet = .export } label: { Label("Export", systemImage: "square.and.arrow.up") }
                .buttonStyle(DeskButton(strong: true)).keyboardShortcut("e").help("Export image  ⌘E")
                .disabled(importing || exporting)
        }.buttonStyle(DeskButton()).padding(.horizontal, 14).frame(height: 60)
    }

    private var toolbarDivider: some View { Divider().frame(height: 23).padding(.horizontal, 4) }

    private var insertTools: some View {
        HStack(spacing: 4) {
            Button { choosingFiles = true } label: { Label("Import", systemImage: "folder.badge.plus") }
                .keyboardShortcut("i").disabled(importing).help("Import from Finder  ⌘I")
            PhotosPicker(selection: $photoItems, maxSelectionCount: nil, selectionBehavior: .ordered, matching: .images) {
                Label("Photos", systemImage: "photo.on.rectangle")
            }.disabled(importing).help("Choose photos from your library")
            Button { pendingText = CollageLayer(text: "") } label: { Label("Text", systemImage: "textformat") }
                .keyboardShortcut("t", modifiers: [.command, .shift]).help("Add text  ⇧⌘T")
            Button { sheet = .objects } label: { Label("Stickers", systemImage: "sparkles") }.help("Add stickers")
            toolbarDivider
            Button { sheet = .templates } label: { Label("Templates", systemImage: "square.grid.2x2") }
                .keyboardShortcut("l", modifiers: [.command, .shift]).help("Browse or save templates  ⇧⌘L")
            Button { sheet = .background } label: { Label("Background", systemImage: "paintpalette") }.help("Change background")
        }
    }

    private var desktopStatus: some View {
        HStack(spacing: 5) {
            Button { showLayers.toggle(); fullScreenCanvas = false } label: { Image(systemName: "sidebar.left") }
                .buttonStyle(DeskButton(selected: showLayers && !fullScreenCanvas)).help("Toggle layers")
            Text(Desk.pixels(studio.collage.exportSize)).font(Desk.small.monospacedDigit())
            if studio.collage.emptySlots > 0 {
                Text("·  \(counted(studio.collage.emptySlots, "empty frame"))").font(Desk.small)
            }
            Spacer()
            if importing || exporting || isSaving {
                ProgressView().controlSize(.small)
                Text(importing ? "Importing…" : isSaving ? "Saving…" : "Exporting…").font(Desk.small)
            }
            wallpaperToggle
            Button { showCanvasGrid.toggle() } label: { Label("Grid", systemImage: "grid") }
                .buttonStyle(DeskButton(selected: showCanvasGrid)).help("Toggle alignment grid")
                .keyboardShortcut("'", modifiers: .command)
            toolbarDivider
            Button { zoom = max(0.5, zoom - 0.25) } label: { Image(systemName: "minus.magnifyingglass") }
                .keyboardShortcut("-").disabled(zoom <= 0.5).help("Zoom out")
            Menu {
                ForEach([0.5, 0.75, 1, 1.5, 2, 3, 4], id: \.self) { value in
                    Button(value == 1 ? "Fit to window" : "\(Int(value * 100))% of fit") { zoom = value }
                }
            } label: { Text("\(Int(zoom * 100))%").font(Desk.label.monospacedDigit()).frame(width: 52) }
            Button { zoom = min(4, zoom + 0.25) } label: { Image(systemName: "plus.magnifyingglass") }
                .keyboardShortcut("=").disabled(zoom >= 4).help("Zoom in")
            Button("Fit") { zoom = 1 }.keyboardShortcut("0").help("Fit to window  ⌘0")
            Button { fullScreenCanvas.toggle() } label: {
                Image(systemName: fullScreenCanvas ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
            }.help(fullScreenCanvas ? "Restore panels" : "Hide panels")
            toolbarDivider
            Button { showInspector.toggle(); fullScreenCanvas = false } label: { Image(systemName: "sidebar.right") }
                .buttonStyle(DeskButton(selected: showInspector && !fullScreenCanvas)).help("Toggle inspector")
        }.buttonStyle(DeskButton()).padding(.horizontal, 14).frame(height: 46).foregroundStyle(Desk.muted)
    }

    private var desktopCanvas: some View {
        GeometryReader { geometry in
            let ratio = studio.collage.canvasRatio
            let width = max(1, min(geometry.size.width - 72, (geometry.size.height - 72) * ratio)) * zoom
            ZStack {
                Color(red: 0.903, green: 0.916, blue: 0.931)
                Canvas { context, size in
                    var dots = Path()
                    for x in stride(from: 10.0, to: size.width, by: 20) {
                        for y in stride(from: 10.0, to: size.height, by: 20) {
                            dots.addEllipse(in: CGRect(x: x, y: y, width: 1.4, height: 1.4))
                        }
                    }
                    context.fill(dots, with: .color(Desk.ink.opacity(0.16)))
                }.allowsHitTesting(false)
                ScrollView([.horizontal, .vertical]) {
                    ZStack {
                        Color.clear.contentShape(Rectangle()).onTapGesture { studio.selected = nil }
                        CanvasView(collage: $studio.collage, selected: $studio.selected, showGrid: showCanvasGrid,
                                   selection: multipleSelection, editLayer: { editingLayerID = studio.selected; sheet = .selection },
                                   beginEdit: studio.beginEdit, endEdit: studio.endEdit,
                                   choosePhoto: chooseFrame)
                            .frame(width: width, height: width / ratio)
                            .shadow(color: .black.opacity(0.15), radius: 14, y: 6)
                        if studio.collage.layers.isEmpty && studio.collage.homeScreenGuide == nil &&
                            studio.collage.backdrop != .designs && studio.collage.backdrop != .photo && width > 205 && width / ratio > 170 {
                            VStack(spacing: 10) {
                                Image(systemName: "photo.badge.plus").font(.system(size: 32)).foregroundStyle(StudioDesign.accent)
                                Text("Drop photos here").font(.headline)
                                Button("Choose files…") { choosingFiles = true }.buttonStyle(DeskButton(bordered: true))
                            }.padding(18).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                        }
                    }.frame(width: max(width + 72, geometry.size.width), height: max(width / ratio + 72, geometry.size.height))
                }.defaultScrollAnchor(.center).scrollDisabled(zoom <= 1)
            }
        }.clipped()
        .overlay { if dropTarget { Rectangle().strokeBorder(StudioDesign.accent, lineWidth: 4) } }
        .dropDestination(for: DesktopImage.self) { files, _ in
            guard !files.isEmpty, !importing else { return false }
            Task { await importFiles(files.map(\.data)) }
            return true
        } isTargeted: { dropTarget = $0 }
    }

    private func chooseFrame(_ id: UUID) {
        guard !importing else { return }
        framePhotoTarget = id
        studio.selected = id
        choosingFramePhoto = true
    }

    private var selectedLayer: CollageLayer? { studio.collage.layers.first { $0.id == studio.selected } }

    private var layerBrowser: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Layers").font(.headline)
                Text(String(studio.collage.layers.count)).font(Desk.small).foregroundStyle(Desk.muted)
                Spacer()
                Button("Arrange…") { sheet = .layers }.disabled(studio.collage.layers.isEmpty)
                    .font(Desk.label).buttonStyle(.plain).foregroundStyle(StudioDesign.accent)
            }.padding(.horizontal, 16).frame(height: 54)
            if studio.collage.layers.count > 6 || !layerSearch.isEmpty {
                DeskSearch(prompt: "Find a layer", text: $layerSearch).focused($searchingLayers).padding(.horizontal, 12).padding(.bottom, 12)
            }
            Divider()
            ScrollViewReader { reader in
                ScrollView {
                    LazyVStack(spacing: 3) {
                        if studio.collage.layers.isEmpty {
                            Text("Imported photos, text and stickers appear here.").font(Desk.small)
                                .foregroundStyle(Desk.muted).padding()
                        } else {
                            let rows = studio.collage.layers.reversed().filter {
                                layerSearch.isEmpty || layerName($0).localizedCaseInsensitiveContains(layerSearch)
                            }
                            if rows.isEmpty { Text("No matching layers").font(Desk.small).padding() }
                            ForEach(rows) { layer in layerRow(layer).id(layer.id) }
                        }
                    }.padding(8)
                }.onChange(of: studio.selected, initial: true) { _, id in
                    if let id { reader.scrollTo(id) }
                }
            }
            Divider()
            HStack(spacing: 3) {
                Button { studio.moveSelected(toFront: true) } label: { Image(systemName: "square.3.layers.3d.top.filled") }.help("Bring to front")
                Button { studio.moveSelected(toFront: false) } label: { Image(systemName: "square.3.layers.3d.bottom.filled") }.help("Send to back")
                Spacer()
                Button { duplicateLayer() } label: { Image(systemName: "plus.square.on.square") }
                    .keyboardShortcut("d").help("Duplicate layer  ⌘D")
                Button { studio.deleteSelected() } label: { Image(systemName: "trash") }.help("Delete layer")
            }.buttonStyle(DeskButton()).padding(9).disabled(studio.selected == nil || multipleSelection.count > 1)
        }.background(Desk.paper)
    }

    private func duplicateLayer() {
        guard var copy = selectedLayer else { return }
        copy.id = UUID(); copy.groupID = nil
        copy.x += 0.03; copy.y += 0.03; copy.constrain()
        studio.collage.layers.append(copy)
        studio.selected = copy.id
    }

    private func layerRow(_ layer: CollageLayer) -> some View {
        let active = layer.id == studio.selected || multipleSelection.contains(layer.id)
        let title = layer.isPhoto ? String(layerName(layer).prefix(while: { $0 != "," })) : layer.displayName
        return HStack(spacing: 6) {
            Button {
                multipleSelection = []
                studio.selected = layer.id
            } label: {
                HStack(spacing: 10) {
                    if layer.photo != nil {
                        PhotoSurface(data: layer.photo, key: layer.id.uuidString, pixels: 104, asynchronous: true) { image in
                            Image(uiImage: image).resizable().scaledToFill()
                        }.frame(width: 32, height: 32).clipShape(RoundedRectangle(cornerRadius: 5))
                    } else {
                        Image(systemName: layer.isPhoto ? "rectangle.dashed" : layer.isText ? "textformat" : "sparkles")
                            .font(.system(size: 16)).frame(width: 32, height: 32)
                            .foregroundStyle(active ? StudioDesign.accent : Desk.muted)
                            .background(.white, in: RoundedRectangle(cornerRadius: 5))
                    }
                    Text(title).font(.system(size: 15, weight: active ? .semibold : .regular)).lineLimit(1)
                    Spacer(minLength: 0)
                }.contentShape(Rectangle())
            }
            if layer.groupID != nil { Image(systemName: "link").font(.caption) }
            if active || hoverLayer == layer.id {
                Button {
                    studio.selected = layer.id; editingLayerID = layer.id; sheet = .selection
                } label: { Image(systemName: "pencil").frame(width: 26, height: 30) }.help("Edit \(title)")
            }
        }.padding(6).buttonStyle(.plain)
            .background(active ? Desk.selected : hoverLayer == layer.id ? .black.opacity(0.04) : .clear,
                        in: RoundedRectangle(cornerRadius: 7))
            .onHover { inside in hoverLayer = inside ? layer.id : nil }
            .overlay(RoundedRectangle(cornerRadius: 7).stroke(dragDestination == layer.id ? StudioDesign.accent : .clear, lineWidth: 2))
            .draggable(layer.id.uuidString)
            .dropDestination(for: String.self) { items, _ in
                guard items.count == 1, let source = UUID(uuidString: items[0]),
                      source != layer.id,
                      let from = studio.collage.layers.firstIndex(where: { $0.id == source }),
                      let to = studio.collage.layers.firstIndex(where: { $0.id == layer.id }) else { return false }
                studio.performEdit { collage in
                    let moved = collage.layers.remove(at: from)
                    collage.layers.insert(moved, at: to)
                }
                multipleSelection = []
                studio.selected = source
                return true
            } isTargeted: { active in dragDestination = active ? layer.id : nil }
            .help("Drag to reorder or right-click for layer actions")
            .accessibilityAddTraits(active ? .isSelected : [])
            .contextMenu {
                Button("Edit…") { studio.selected = layer.id; editingLayerID = layer.id; sheet = .selection }
                Button("Duplicate") { studio.selected = layer.id; duplicateLayer() }
                Button("Bring to front") { studio.selected = layer.id; studio.moveSelected(toFront: true) }
                Button("Send to back") { studio.selected = layer.id; studio.moveSelected(toFront: false) }
                Divider()
                Button("Delete", role: .destructive) { studio.selected = layer.id; studio.deleteSelected() }
            }
    }
    private var inspector: some View {
        VStack(spacing: 0) {
            HStack {
                let label = selectedLayer.map { $0.isPhoto ? "Photo" : $0.isText ? "Text" : "Sticker" } ?? "Canvas"
                Text(multipleSelection.count > 1 ? "\(multipleSelection.count) layers" : label).font(.headline)
                Spacer()
                if studio.selected != nil {
                    Button("Canvas") { studio.selected = nil; multipleSelection = [] }
                        .font(Desk.label).foregroundStyle(StudioDesign.accent).buttonStyle(.plain).help("Deselect all")
                } else {
                    Button { sheet = .canvas } label: { Image(systemName: "slider.horizontal.3") }
                        .buttonStyle(DeskButton()).help("Canvas settings")
                }
            }.padding(.horizontal, 18).frame(height: 54)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let layer = selectedLayer {
                        layerInspector(layer).id(layer.id)
                    } else {
                        canvasInspector
                    }
                }.padding(18).frame(maxWidth: .infinity, alignment: .leading)
            }
        }.background(.white)
    }

    private var canvasInspector: some View {
        Group {
            Desk.heading("Size")
            VStack(spacing: 3) {
                DeskFormatPicker(format: canvasFormat, wallpaper: canvasWallpaper.wrappedValue)
                phoneWallpaperMenu
            }
            if studio.collage.format == .wallpaper {
                Button("Customize dimensions…") { sheet = .canvas }.font(Desk.label)
            }
            Divider()
            Desk.heading("Background")
            HStack(spacing: 7) {
                ForEach([Paint.white, Paint.cream, Paint(0.94,0.77,0.66), Paint(0.69,0.79,0.74),
                         Paint(0.52,0.65,0.78), Paint(0.12,0.15,0.22)], id: \.red) { color in
                    Button {
                        studio.replaceCanvas { $0.backdrop = .color; $0.primary = color; $0.paperTexture = nil }
                    } label: {
                        Circle().fill(color.color).aspectRatio(1, contentMode: .fit)
                            .overlay(Circle().stroke(Desk.line))
                            .overlay { if studio.collage.backdrop == .color && studio.collage.primary == color {
                                Image(systemName: "checkmark").font(.caption.bold()).foregroundStyle(color.red > 0.55 ? Desk.ink : Color.white)
                            } }
                    }.buttonStyle(.plain).accessibilityLabel("Set background color")
                }
                ColorPicker("Custom color", selection: Binding(get: { studio.collage.primary.color }, set: { value in
                    studio.replaceCanvas { $0.backdrop = .color; $0.primary = Paint(value); $0.paperTexture = nil }
                })).labelsHidden()
            }.frame(height: 28)
            if studio.collage.backdrop == .designs && WallpaperDesign.find(studio.collage.wallpaperDesign).border != nil {
                Text(WallpaperDesign.find(studio.collage.wallpaperDesign).name).font(Desk.small).foregroundStyle(Desk.muted)
                HStack(spacing: 3) {
                    ForEach(WallpaperDesign.journals) { design in
                        if let border = design.border {
                            Button {
                                studio.replaceCanvas { $0.wallpaperDesign = design.id }
                            } label: { Image(systemName: border.symbol).frame(maxWidth: .infinity) }
                                .buttonStyle(DeskButton(selected: design.id == studio.collage.wallpaperDesign))
                                .help(border.label).accessibilityLabel(border.label)
                        }
                    }
                }
            }
            inspectorButton("All backgrounds…", "paintpalette") { sheet = .background }
            Divider()
            Desk.heading("Layout")
            inspectorButton("Choose template…", "square.grid.2x2") { sheet = .templates }
            if studio.collage.emptySlots > 0 {
                PhotosPicker(selection: $photoItems, maxSelectionCount: nil, selectionBehavior: .ordered, matching: .images) {
                    Label(photoAction, systemImage: "photo.badge.plus").frame(maxWidth: .infinity, alignment: .leading)
                }.buttonStyle(DeskButton(strong: true)).disabled(importing)
            }
        }
    }

    private func inspectorButton(_ label: String, _ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(label, systemImage: symbol).frame(maxWidth: .infinity, alignment: .leading)
        }.buttonStyle(DeskButton(bordered: true))
    }

    @ViewBuilder private func layerInspector(_ layer: CollageLayer) -> some View {
        if multipleSelection.count > 1 {
            inspectorButton("Align and group…", "square.3.layers.3d") { sheet = .layers }
            Button("Delete selection", role: .destructive) { deleteMultiple() }
        } else {
            if layer.isPhoto {
                inspectorButton(layer.photo == nil ? "Photo library…" : "Replace photo…", "photo") { chooseFrame(layer.id) }
                inspectorButton("Choose file…", "folder") { choosingReplacement = true }
            }
            Button { editingLayerID = layer.id; sheet = .selection } label: {
                Label(layer.isPhoto ? "Crop and style…" : layer.isText ? "Edit text…" : "Edit sticker…", systemImage: "pencil")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }.buttonStyle(DeskButton(strong: true))
        }
        Divider()
        Desk.heading("Transform")
        valueControl("Width", layer, \.width, range: 1...150, multiplier: 100, suffix: "%")
        valueControl("Rotation", layer, \.angle, range: -180...180, suffix: "°")
        valueControl("Center X", layer, \.x, range: 0...100, multiplier: 100, suffix: "%")
        valueControl("Center Y", layer, \.y, range: 0...100, multiplier: 100, suffix: "%")
        HStack {
            Button { updateSelection { $0.x = 0.5 } } label: { Image(systemName: "align.horizontal.center") }.help("Center horizontally")
            Button { updateSelection { $0.y = 0.5 } } label: { Image(systemName: "align.vertical.center") }.help("Center vertically")
            Spacer()
            Button("Straighten") { updateSelection { $0.angle = 0 } }.disabled(layer.angle == 0)
        }.buttonStyle(DeskButton(bordered: true))
        if multipleSelection.count < 2 {
            Divider()
            if layer.isText {
                Desk.heading("Typography")
                Picker("Font", selection: property(layer, \.typeface)) {
                    ForEach(Typeface.allCases, id: \.self) { face in Text(face.rawValue).tag(face) }
                }.pickerStyle(.menu)
                valueControl("Type size", layer, \.fontSize, range: 8...220)
                ColorPicker("Text color", selection: paintBinding(property(layer, \.textColor)))
            } else if layer.isPhoto {
                Desk.heading("Frame")
                Picker("Border", selection: property(layer, \.borderStyle)) {
                    Text("Default").tag(nil as PhotoBorderStyle?)
                    ForEach(PhotoBorderStyle.allCases, id: \.self) { style in Text(style.rawValue).tag(Optional(style)) }
                }.pickerStyle(.menu)
                valueControl("Thickness", layer, \.border, range: 0...60)
                ColorPicker("Border color", selection: paintBinding(property(layer, \.borderColor)))
                inspectorButton("Decorations…", "paperclip") { sheet = .decorations }
            }
            inspectorButton("Duplicate layer", "plus.square.on.square", action: duplicateLayer)
        }
    }

    private func property<T>(_ layer: CollageLayer, _ field: WritableKeyPath<CollageLayer,T>) -> Binding<T> {
        Binding(get: {
            (studio.collage.layers.first { $0.id == layer.id } ?? layer)[keyPath: field]
        }, set: { value in
            guard let i = studio.collage.layers.firstIndex(where: { $0.id == layer.id }) else { return }
            studio.collage.layers[i][keyPath: field] = value
        })
    }

    private func valueControl(_ label: String, _ layer: CollageLayer, _ field: WritableKeyPath<CollageLayer,Double>,
                              range: ClosedRange<Double>, multiplier: Double = 1, suffix: String = "") -> some View {
        let value = Binding<Double>(get: { property(layer, field).wrappedValue * multiplier }, set: { number in
            guard number.isFinite, studio.selected == layer.id else { return }
            let adjusted = min(range.upperBound, max(range.lowerBound, number)) / multiplier
            if field == \.fontSize || field == \.border { property(layer, field).wrappedValue = adjusted }
            else { updateSelection { $0[keyPath: field] = adjusted } }
        })
        return VStack(spacing: 3) {
            HStack {
                Text(label).font(Desk.label)
                Spacer()
                TextField(label, value: value, format: .number.precision(.fractionLength(0...1)))
                    .focused($editingNumber, equals: label)
                    .multilineTextAlignment(.trailing).textFieldStyle(.roundedBorder).font(Desk.small.monospacedDigit()).frame(width: 75)
                Text(suffix).font(Desk.small).foregroundStyle(Desk.muted)
            }
            Slider(value: value, in: range, onEditingChanged: { editing in
                if editing { studio.beginEdit() } else { studio.endEdit() }
            }).accessibilityLabel(label)
        }
    }

    private func importFiles(_ dropped: [Data], urls: [URL] = []) async {
        guard !importing else { return }
        importing = true
        defer { importing = false }
        var images: [Data] = []
        for url in urls {
            let read = url.startAccessingSecurityScopedResource()
            defer { if read { url.stopAccessingSecurityScopedResource() } }
            if let data = try? await Task.detached(operation: { try Data(contentsOf: url) }).value,
               let photo = try? await ImagePipeline.load(data) { images.append(photo) }
        }
        for data in dropped {
            if let photo = try? await ImagePipeline.load(data) { images.append(photo) }
        }
        studio.performEdit { collage in
            for image in images { studio.selected = collage.addPhoto(image) }
        }
        let failures = urls.count + dropped.count - images.count
        if failures > 0 { studio.message = "\(counted(failures, "image")) could not be opened." }
    }
    #endif

    #if !targetEnvironment(macCatalyst)
    private var header: some View {
        HStack(spacing: 12) {
            Button { Task { if await studio.saveAsync(final: true) { dismiss() } } } label: {
                Image(systemName: "chevron.left").font(.headline).frame(width: 44, height: 44)
            }.disabled(importing || exporting).accessibilityLabel("Projects")
            VStack(alignment: .leading, spacing: 2) {
                Text(projectTitle).font(.headline).lineLimit(1)
                Text(studio.collage.format.rawValue).font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            Button { sheet = .export } label: {
                Label("Export", systemImage: "square.and.arrow.up").font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 16).frame(height: 42).foregroundStyle(.white)
                    .background(StudioDesign.accent, in: Capsule())
            }.disabled(importing || exporting).accessibilityLabel("Export collage")

        }.padding(.horizontal, 12).padding(.vertical, 8).background(.white)
    }
    private var workspace: some View {
        GeometryReader { proxy in
            let availableWidth = max(1, proxy.size.width - (fullScreenCanvas ? 32 : 40))
            let availableHeight = max(1, proxy.size.height - 120)
            let canvasWidth = min(availableWidth, availableHeight * studio.collage.canvasRatio)
            VStack(spacing: 10) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 2) {
                        Button { studio.undo() } label: { Image(systemName: "arrow.uturn.backward").frame(width: 44, height: 44) }.disabled(studio.undoHistory.isEmpty).accessibilityLabel("Undo")

                        Button { studio.redo() } label: { Image(systemName: "arrow.uturn.forward").frame(width: 44, height: 44) }.disabled(studio.redoHistory.isEmpty).accessibilityLabel("Redo")

                        Divider().frame(height: 20).padding(.horizontal, 3)
                        Button { showCanvasGrid.toggle() } label: { Image(systemName: "grid").frame(width: 44, height: 44).background(showCanvasGrid ? StudioDesign.accent.opacity(0.1) : .clear, in: RoundedRectangle(cornerRadius: 10)) }
                            .accessibilityLabel(showCanvasGrid ? "Hide grid lines" : "Show grid lines").accessibilityValue(showCanvasGrid ? "On" : "Off")
                        wallpaperToggle
                        Spacer(minLength: 0)
                        Button { sheet = .canvas } label: { Label("Canvas", systemImage: "aspectratio").font(.caption).frame(minHeight: 44) }.accessibilityLabel("Canvas settings")
                        Button { withAnimation(.easeInOut(duration: 0.2)) { fullScreenCanvas.toggle() } } label: {
                            Image(systemName: fullScreenCanvas ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right").frame(width: 44, height: 44)
                        }.accessibilityLabel(fullScreenCanvas ? "Exit full screen" : "Full screen canvas")
                    }.frame(minWidth: availableWidth)
                }.frame(width: availableWidth, height: 44)
                Spacer(minLength: 0)
                ZStack {
                    CanvasView(collage: $studio.collage, selected: $studio.selected, showGrid: showCanvasGrid, selection: multipleSelection, editLayer: { editingLayerID = studio.selected; sheet = .selection }, beginEdit: studio.beginEdit, endEdit: studio.endEdit, choosePhoto: { id in
                        guard !importing else { return }
                        framePhotoTarget = id; studio.selected = id; choosingFramePhoto = true
                    })
                    if studio.collage.layers.isEmpty && studio.collage.homeScreenGuide == nil && studio.collage.backdrop != .designs && studio.collage.backdrop != .photo {
                        PhotosPicker(selection: $photoItems, maxSelectionCount: nil, selectionBehavior: .ordered, matching: .images) {
                            VStack(spacing: 10) {
                                Image(systemName: "plus.circle.fill").font(.system(size: 34))
                                Text("Add your first photo").font(.headline)
                                Text("Use Add for text or stickers").font(.caption)
                            }.padding(20).foregroundStyle(StudioDesign.ink).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20))
                        }.buttonStyle(.plain).disabled(importing).accessibilityLabel("Add your first photo")
                    }
                }.frame(width: canvasWidth, height: canvasWidth / studio.collage.canvasRatio)
                    .shadow(color: .black.opacity(0.08), radius: 16, y: 5)
                    .contextMenu { Button("Select objects…", systemImage: "square.stack.3d.up") { multipleSelection = []; sheet = .layers } }
                Spacer(minLength: 0)
                Text(studio.collage.layers.isEmpty ? "" : studio.selected == nil ? "Tap an item to select · Double-tap to edit" : "Drag to move · Resize at bottom right")
                    .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    .frame(maxWidth: availableWidth)
            }.padding(.vertical, 10).frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
    private var controls: some View {
        VStack(spacing: 0) {
            if studio.selected != nil { selectionControls.padding(.horizontal, 20).padding(.top, 8); Divider().padding(.top, 8) }
            if importing || exporting { ProgressView(importing ? "Importing photos…" : "Preparing your image…").font(.caption).padding(8) }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: typeSize.isAccessibilitySize ? 2 : 4), spacing: 4) {
                Button { sheet = .add } label: { StudioTool(title: "Add", symbol: "plus.circle.fill") }.disabled(importing).accessibilityLabel("Add content")
                Button { sheet = .background } label: { StudioTool(title: "Backgrounds", symbol: "rectangle.fill") }.disabled(importing).accessibilityLabel("Backgrounds")
                Button { sheet = .templates } label: { StudioTool(title: "Templates", symbol: "square.grid.2x2") }.disabled(importing)
                Button { sheet = .layers } label: { StudioTool(title: "Arrange", symbol: "square.3.layers.3d") }.disabled(studio.collage.layers.isEmpty).accessibilityLabel("Arrange objects")
            }.buttonStyle(.plain).padding(.horizontal, 16).padding(.vertical, 8)
        }.background(.white, ignoresSafeAreaEdges: .bottom)
    }
    @ViewBuilder private var selectionControls: some View {
        if let layer = studio.collage.layers.first(where: { $0.id == studio.selected }) {
            VStack(spacing: 4) {
                HStack {
                    Text(multipleSelection.count > 1 ? "\(multipleSelection.count) selected" : layer.isPhoto ? "Photo" : layer.isText ? "Text" : "Sticker").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                    Spacer()
                    Button { withAnimation { showPositionSliders.toggle() } } label: { Label("Position", systemImage: showPositionSliders ? "chevron.down" : "chevron.up").font(.caption).frame(minHeight: 44) }
                        .accessibilityLabel(showPositionSliders ? "Hide position sliders" : "Show position sliders")
                    Button { studio.selected = nil; multipleSelection = [] } label: { Image(systemName: "xmark").frame(width: 44, height: 44) }.accessibilityLabel("Deselect item")
                }
                HStack(spacing: 12) {
                    Text(layer.isText ? "Width" : "Size").font(.caption)
                    Slider(value: Binding(get: { studio.collage.layers.first(where: { $0.id == layer.id })?.width ?? layer.width }, set: { width in updateSelection { $0.resize(by: width / $0.width) } }), in: 0.12...1.5, onEditingChanged: { if $0 { studio.beginEdit() } else { studio.endEdit() } }).accessibilityLabel("Selected layer size")
                    if multipleSelection.count < 2 {
                        Button { editingLayerID = layer.id; sheet = .selection } label: {
                            Label("Edit", systemImage: "pencil").font(.subheadline).frame(minWidth: 44, minHeight: 44)
                        }.accessibilityLabel("Edit selected item")
                    }
                    Menu {
                        if multipleSelection.count > 1 {
                            Button("Arrange selected items") { sheet = .layers }
                            Button("Delete \(multipleSelection.count) items", systemImage: "trash", role: .destructive) { deleteMultiple() }
                        } else {
                            Button("Duplicate", systemImage: "plus.square.on.square") { var copy = layer; copy.id = UUID(); copy.x += 0.03; copy.y += 0.03; copy.constrain(); studio.collage.layers.append(copy); studio.selected = copy.id }
                            Button("To front", systemImage: "square.3.layers.3d.top.filled") { studio.moveSelected(toFront: true) }.accessibilityIdentifier("quickBringToFront")
                            Button("To back", systemImage: "square.3.layers.3d.bottom.filled") { studio.moveSelected(toFront: false) }.accessibilityIdentifier("quickSendToBack")
                            if layer.isPhoto { Button("Decorate", systemImage: "paperclip") { sheet = .decorations } }
                            Button("Center horizontally") { updateSelection { $0.x = 0.5 } }
                            Button("Center vertically") { updateSelection { $0.y = 0.5 } }
                            Button("Straighten") { updateSelection { $0.angle = 0 } }
                            Button("Delete", systemImage: "trash", role: .destructive) { studio.deleteSelected() }
                        }
                    } label: { Image(systemName: "ellipsis").frame(width: 44, height: 44) }.accessibilityLabel("Selection actions")
                }
                if showPositionSliders { positionSlider("Horizontal", keyPath: \.x, selectedLayer: layer); positionSlider("Vertical", keyPath: \.y, selectedLayer: layer) }
            }
        }
    }
    #endif
    private var photoAction: String {
        studio.collage.emptySlots == 0 ? "Photos" : "Fill \(counted(studio.collage.emptySlots, "frame"))"
    }
    private var addPanel: some View {
        let fillingFrames = studio.collage.emptySlots > 0
        return ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Make it personal").font(.largeTitle.bold())
                Text("Everything you add can be moved, resized, and edited on the canvas.").foregroundStyle(.secondary)
                PhotosPicker(selection: $photoItems, maxSelectionCount: nil, selectionBehavior: .ordered, matching: .images) {
                    HStack(spacing: 16) {
                        Image(systemName: "photo.on.rectangle.angled").font(.title).frame(width: 48)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(photoAction).font(.headline)
                            Text(fillingFrames ? "Extra photos go on the canvas." : "Choose one or more from your library")
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                    }.padding(20).foregroundStyle(StudioDesign.ink).background(.white, in: RoundedRectangle(cornerRadius: 18))
                }.disabled(importing).accessibilityLabel(studio.collage.emptySlots == 0 ? "Add photos" : photoAction)
                    .accessibilityHint(studio.collage.emptySlots == 0 ? "" : "Extra photos go on the canvas.")
                StudioChoice(title: "Text", detail: "A caption, quote, or verse.", symbol: "textformat") { pendingText = CollageLayer(text: "") }.accessibilityLabel("Add text")
                StudioChoice(title: "Stickers", detail: "Shapes, emoji, and decorative details.", symbol: "sparkles") { sheet = .objects }.accessibilityLabel("Add stickers")
            }.padding(24).frame(maxWidth: 700).frame(maxWidth: .infinity)
        }.background(StudioDesign.workspace)
    }
    private var exportPanel: some View {
        #if targetEnvironment(macCatalyst)
        HStack(spacing: 0) {
            CanvasView(collage: .constant(studio.collage.withoutEmptyFrames), selected: .constant(nil), editing: false)
                .aspectRatio(studio.collage.canvasRatio, contentMode: .fit)
                .shadow(color: .black.opacity(0.12), radius: 10, y: 3)
                .padding(34).frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Desk.paper).accessibilityLabel("Export preview")
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(projectTitle).font(.title2.bold()).lineLimit(2)
                    Text(Desk.pixels(studio.collage.exportSize)).font(Desk.small).foregroundStyle(Desk.muted)
                    Desk.heading("Image format")
                    Picker("Image format", selection: $exportJPEG) {
                        Text("PNG").tag(false)
                        Text("JPEG").tag(true)
                    }.pickerStyle(.segmented).labelsHidden()
                    Text(exportJPEG ? "Smaller file for sharing" : "Lossless image for maximum quality").font(Desk.small).foregroundStyle(Desk.muted)
                    if studio.collage.emptySlots > 0 {
                        Label("\(counted(studio.collage.emptySlots, "empty frame")) will be omitted.", systemImage: "info.circle").font(Desk.small)
                        PhotosPicker(selection: $photoItems, maxSelectionCount: nil, selectionBehavior: .ordered, matching: .images) {
                            Label(photoAction, systemImage: "photo.badge.plus")
                        }.font(Desk.label)
                    }
                    Divider()
                    Button { sheet = nil; toFinder = true; export(saveToPhotos: false) } label: {
                        Label("Save image as…", systemImage: "folder").frame(maxWidth: .infinity, alignment: .leading)
                    }.buttonStyle(DeskButton(strong: true)).keyboardShortcut(.defaultAction)
                    inspectorButton("Save to Photos", "photo.on.rectangle") { sheet = nil; export(saveToPhotos: true) }
                    inspectorButton("Share image…", "square.and.arrow.up") { sheet = nil; export(saveToPhotos: false) }
                    if studio.collage.format == .wallpaper {
                        NavigationLink("Wallpaper alignment tips") { WallpaperSetupHelp().navigationTitle("Wallpaper alignment") }
                    }
                }.padding(24).disabled(exporting)
            }.frame(width: 330)
        }.background(.white)
        #else
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                CanvasView(collage: .constant(studio.collage.withoutEmptyFrames), selected: .constant(nil), editing: false)
                    .aspectRatio(studio.collage.canvasRatio, contentMode: .fit).frame(maxHeight: 320).frame(maxWidth: .infinity)
                    .accessibilityLabel("Export preview")
                VStack(alignment: .leading, spacing: 8) {
                    Text(studio.collage.emptySlots == 0 ? "Ready to share" : "\(counted(studio.collage.emptySlots, "empty frame")) won’t appear").font(.title.bold())
                    Text("\(Int(studio.collage.exportSize.width)) × \(Int(studio.collage.exportSize.height)) pixels").font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
                }
                Picker("File format", selection: $exportJPEG) { Text("PNG · Best quality").tag(false); Text("JPEG · Smaller file").tag(true) }.pickerStyle(.segmented)
                if studio.collage.emptySlots > 0 {
                    PhotosPicker(selection: $photoItems, maxSelectionCount: nil, selectionBehavior: .ordered, matching: .images) {
                        Label(photoAction, systemImage: "photo.badge.plus").frame(maxWidth: .infinity, minHeight: 44)
                    }.buttonStyle(.bordered)
                }
                Button { sheet = nil; export(saveToPhotos: true) } label: { Label("Save to Photos", systemImage: "square.and.arrow.down") }.buttonStyle(StudioPrimaryButton()).disabled(exporting)
                Button { sheet = nil; export(saveToPhotos: false) } label: { Label("Share image", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity).padding(14) }.disabled(exporting)
                if studio.collage.format == .wallpaper { NavigationLink("Wallpaper alignment tips") { WallpaperSetupHelp().navigationTitle("Wallpaper alignment") } }
            }.padding(24).frame(maxWidth: 650).frame(maxWidth: .infinity)
        }.background(StudioDesign.workspace)
        #endif
    }
    @ViewBuilder private var wallpaperToggle: some View {
        if studio.collage.homeScreenGuide != nil {
            Button { studio.collage.homeScreenGuide?.visible.toggle() } label: {
                Image(systemName: studio.collage.homeScreenGuide?.visible == true ? "iphone.slash" : "iphone")
                    .frame(width: 44, height: 44)
            }.accessibilityLabel(studio.collage.homeScreenGuide?.visible == true ? "Show selected background" : "Show Home Screen screenshot")
        }
    }
    private func positionSlider(_ title: String, keyPath: WritableKeyPath<CollageLayer, Double>, selectedLayer: CollageLayer) -> some View {
        let position = Binding<Double>(get: {
            studio.collage.layers.first(where: { $0.id == selectedLayer.id })?[keyPath: keyPath] ?? selectedLayer[keyPath: keyPath]
        }, set: { value in
            updateSelection { $0[keyPath: keyPath] = value }
        })
        return HStack(spacing: 12) {
            Text(title).font(.caption).frame(width: 65, alignment: .leading)
            Slider(value: position, in: 0...1, onEditingChanged: { if $0 { studio.beginEdit() } else { studio.endEdit() } })
                .accessibilityLabel("Selected layer \(title.lowercased()) position")
            Text("\(Int((position.wrappedValue * 100).rounded()))%")
                .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                .frame(width: 38, alignment: .trailing)
        }.frame(minHeight: 32)
    }
    private func updateSelection(_ update: (inout CollageLayer) -> Void) {
        guard let index = studio.collage.layers.firstIndex(where: { $0.id == studio.selected }) else { return }
        var updated = studio.collage.layers[index]; update(&updated)
        studio.collage.transformLayer(id: updated.id, to: updated, selection: multipleSelection)
    }
    private func setSelectedAccent(_ accent: PhotoAccent?) {
        guard let index = studio.collage.layers.firstIndex(where: { $0.id == studio.selected && $0.isPhoto }) else { return }
        studio.collage.layers[index].photoAccent = accent
    }
    private var templatesPanel: some View {
        VStack(spacing: 0) {
            Button("Save layout as template", systemImage: "square.and.arrow.down") {
                templateName = ""; namingTemplate = true
            }.padding().disabled(studio.collage.layers.isEmpty)
            TemplateGallery(apply: { _, layout, copy in
                sheet = nil
                if copy {
                    copying = true
                    Task {
                        defer { copying = false }
                        if await studio.openLayoutCopy(layout) { projectTitle += " copy"; multipleSelection = [] }
                    }
                } else {
                    studio.replaceCanvas { $0 = layout }
                    studio.selected = nil
                }
            }, customTemplates: studio.customTemplates, deleteCustom: { studio.deleteTemplate(id: $0) }, renameCustom: { studio.renameTemplate(id: $0, name: $1) }, current: studio.collage, canCopy: canCopy,
               wallpaper: studio.collage.homeScreenGuide?.size ?? (studio.collage.format == .wallpaper ? studio.collage.wallpaper ?? .thisDevice : .thisDevice), targetFormat: studio.collage.format)
        }
        .alert("Save layout as template", isPresented: $namingTemplate) {
            TextField("Template name", text: $templateName)
            Button("Cancel", role: .cancel) {}
            Button("Save") { studio.saveTemplate(name: templateName) }
                .disabled(templateName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        } message: { Text("Saves the layout, text, background colors, and decorations in My templates. Photo frames become empty slots for new photos.") }
    }
    private func toolLabel(_ title: String, _ icon: String) -> some View {
        VStack(spacing: 6) { Image(systemName: icon).font(.system(size: 22, weight: .regular)).frame(width: 28, height: 28); Text(title).font(.system(size: 11, weight: .medium)).lineLimit(1) }
            .frame(maxWidth: .infinity).frame(minHeight: 48).contentShape(Rectangle())
    }
    private var canvasFormat: Binding<CanvasFormat> {
        Binding(get: { studio.collage.format }, set: { format in
            let size = studio.collage.wallpaper ?? .thisDevice
            studio.replaceCanvas { $0.changeCanvas(to: format, wallpaper: size) }
        })
    }
    private var canvasWallpaper: Binding<WallpaperSize> {
        Binding(get: { studio.collage.wallpaper ?? .thisDevice }, set: { size in
            studio.replaceCanvas(coalescing: true) { $0.changeCanvas(to: .wallpaper, wallpaper: size) }
        })
    }
    #if targetEnvironment(macCatalyst)
    private var phoneWallpaperMenu: some View {
        PhoneWallpaperMenu(selected: studio.collage.format == .wallpaper ? studio.collage.wallpaper : nil) { size in
            studio.replaceCanvas { $0.changeCanvas(to: .wallpaper, wallpaper: size) }
        }
    }
    #endif
    private var canvasPanel: some View {
        Form {
            Section("Canvas size") {
                Picker("Canvas", selection: canvasFormat) { ForEach(CanvasFormat.allCases, id: \.self) { Text($0.rawValue).tag($0) } }
                #if targetEnvironment(macCatalyst)
                phoneWallpaperMenu
                #endif
                if studio.collage.format == .wallpaper { WallpaperControls(size: canvasWallpaper) }
                CanvasSizePreview(format: studio.collage.format, wallpaper: studio.collage.wallpaper ?? .thisDevice)
            }
            Section("Alignment") {
                Toggle("Grid lines", isOn: $showCanvasGrid)
                Button("Home Screen screenshot…", systemImage: "iphone") { sheet = .homeGuide }
                Text("Alignment guides stay out of your exported image.").font(.caption).foregroundStyle(.secondary)
            }
            Section { Button("Blank slate", systemImage: "arrow.counterclockwise", role: .destructive) { reset = true }.disabled(importing) }
        }
            .alert("Reset to a blank slate?", isPresented: $reset) {
                Button("Reset canvas", role: .destructive) { studio.resetCanvas(); sheet = nil }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Removes all photos, text, decorations, and the background from this draft. Keeps your canvas dimensions and saved templates. Use Undo to restore this draft.")
            }
    }
    private var editingCollage: Collage {
        var draft = studio.collage
        if let pendingText { draft.layers.append(pendingText) }
        return draft
    }
    @ViewBuilder private var selectionPanel: some View {
        if let selectedLayer = editingCollage.layers.first(where: { $0.id == (pendingText?.id ?? editingLayerID) }) {
            LayerEditingSession(collage: editingCollage, id: selectedLayer.id, addingText: pendingText != nil, commit: { original, draft, id in
                var base = original
                if pendingText != nil { base.layers.removeAll { $0.id == id } }
                studio.commitLayer(original: base, draft: draft, id: id)
                sheet = nil; pendingText = nil
            }, cancel: { sheet = nil; pendingText = nil })

        } else { ContentUnavailableView("Select a layer", systemImage: "square.dashed", description: Text("Select a photo or text box on your canvas.")) }
    }
    private func deleteMultiple() {
        studio.performEdit { $0.layers.removeAll { multipleSelection.contains($0.id) } }
        multipleSelection = []
        studio.selected = nil
    }
    private func layerName(_ layer: CollageLayer) -> String {
        guard layer.isPhoto else { return layer.displayName }
        let photos = studio.collage.layers.filter(\.isPhoto)
        let index = (photos.firstIndex { $0.id == layer.id } ?? 0) + 1
        let row = layer.y < 0.33 ? "top" : layer.y > 0.67 ? "bottom" : "middle"
        let column = layer.x < 0.33 ? "left" : layer.x > 0.67 ? "right" : "center"
        return "\(layer.displayName) \(index), \(row) \(column)"
    }
    private var layersPanel: some View {
        List {
            Section {
                ForEach(studio.collage.layers.reversed()) { layer in
                    HStack {
                        Button {
                            if multipleSelection.contains(layer.id) { multipleSelection.remove(layer.id) }
                            else { multipleSelection.insert(layer.id) }
                            studio.selected = multipleSelection.contains(layer.id) ? layer.id : multipleSelection.first
                        } label: {
                            HStack {
                                Image(systemName: multipleSelection.contains(layer.id) ? "checkmark.circle.fill" : "circle")
                                if layer.photo != nil {
                                    PhotoSurface(data: layer.photo, key: layer.id.uuidString, pixels: 128, asynchronous: true) { image in
                                        Image(uiImage: image).resizable().scaledToFill()
                                    }.frame(width: 44, height: 44).clipShape(RoundedRectangle(cornerRadius: 6))
                                }
                                Text(layerName(layer)).lineLimit(2).foregroundStyle(.primary)
                            }.frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
                        }.buttonStyle(.plain).accessibilityLabel("Select " + layerName(layer))
                            .accessibilityAddTraits(multipleSelection.contains(layer.id) ? .isSelected : [])
                        if layer.groupID != nil { Image(systemName: "square.3.layers.3d").accessibilityLabel("Grouped") }
                        Button { studio.selected = layer.id; editingLayerID = layer.id; sheet = .selection } label: { Image(systemName: "pencil").frame(width: 44, height: 44) }
                            .buttonStyle(.plain).accessibilityLabel("Edit " + layerName(layer))
                    }
                }
            } header: { Text("Select objects · frontmost first") } footer: { Text("Select several objects to move or resize them together. Group them to keep that relationship.") }
            Section("Selection") {
                Button("Select all") { multipleSelection = Set(studio.collage.layers.map(\.id)); studio.selected = multipleSelection.first }
                Button("Clear selection") { multipleSelection = []; studio.selected = nil }
                Button("Group selected") {
                    let group = UUID()
                    studio.performEdit { collage in for i in collage.layers.indices where multipleSelection.contains(collage.layers[i].id) { collage.layers[i].groupID = group } }
                }.disabled(multipleSelection.count < 2)
                Button("Ungroup selected") {
                    let groups = Set(studio.collage.layers.filter { multipleSelection.contains($0.id) }.compactMap(\.groupID))
                    studio.performEdit { collage in for i in collage.layers.indices where collage.layers[i].groupID.map({ groups.contains($0) }) == true { collage.layers[i].groupID = nil } }
                }.disabled(multipleSelection.isEmpty)
                Button("Delete \(counted(multipleSelection.count, "item"))", role: .destructive) {
                    deleteMultiple()
                }.disabled(multipleSelection.isEmpty)
            }
            Section("Align & space") {
                ForEach(["Left", "Center", "Right", "Top", "Middle", "Bottom", "Space horizontally", "Space vertically"], id: \.self) { action in
                    Button(action) { studio.performEdit { $0.align(multipleSelection, action: action) } }
                        .disabled(multipleSelection.count < (action.hasPrefix("Space") ? 3 : 2))
                }
            }
        }
    }
    private func imageData(_ item: PhotosPickerItem) async throws -> Data {
        guard let raw = try await item.loadTransferable(type: Data.self), let data = try? await ImagePipeline.load(raw) else {
            throw NSError(domain: "LotsOfFrames", code: 1, userInfo: [NSLocalizedDescriptionKey: "This photo could not be loaded. Try another image or check that the original is available in iCloud."])
        }
        return data
    }
    private func importPhotos(_ items: [PhotosPickerItem]) async {
        importing = true
        defer { importing = false; photoItems = [] }
        var failures = 0
        for item in items {
            do { let data = try await imageData(item); if let id = studio.collage.addPhoto(data) { studio.selected = id } }
            catch { failures += 1 }
        }
        if failures > 0 { studio.message = "\(counted(failures, "photo")) could not be loaded. Check your connection for iCloud photos and try again." }
    }
    private var emptyFrameTitle: String {
        let count = studio.collage.emptySlots
        return count == 1 ? "1 frame is still empty" : "\(count) frames are still empty"
    }
    @MainActor private func export(saveToPhotos: Bool, skipEmptyFrames: Bool = false) {
        if !skipEmptyFrames && studio.collage.emptySlots > 0 { emptyFrameExport = saveToPhotos; return }
        #if targetEnvironment(macCatalyst)
        let saveFile = toFinder
        toFinder = false
        #endif
        exporting = true
        let snapshot = skipEmptyFrames ? studio.collage.withoutEmptyFrames : studio.collage
        let jpeg = exportJPEG
        Task { @MainActor in
            defer { exporting = false }
            // Let the progress indicator appear before the main-thread render starts.
            try? await Task.sleep(for: .milliseconds(60))
            await DecodedImages.prepareExport(snapshot)
            let renderer = ImageRenderer(content: CanvasView(collage: .constant(snapshot), selected: .constant(nil), editing: false)
                .frame(width: snapshot.exportSize.width, height: snapshot.exportSize.height).environment(\.exportRendering, true))
            renderer.scale = 1
            guard let image = renderer.uiImage else { studio.message = "Unable to render this collage."; return }
            guard let data = await Task.detached(priority: .userInitiated, operation: { jpeg ? image.jpegData(compressionQuality: 0.92) : image.pngData() }).value else {
                studio.message = "Unable to render this collage. Please try again."; return
            }
            do {
                if saveToPhotos {
                    let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
                    guard status == .authorized || status == .limited else {
                        studio.message = "Allow LotsOfFrames to add photos in Settings, or use Share image to export your collage."; return
                    }
                    try await PHPhotoLibrary.shared().performChanges {
                        let request = PHAssetCreationRequest.forAsset()
                        request.addResource(with: .photo, data: data, options: nil)
                    }
                    studio.message = snapshot.format == .wallpaper ? "Wallpaper saved at \(Int(snapshot.exportSize.width)) × \(Int(snapshot.exportSize.height)) pixels. In iOS Wallpaper settings, pinch closed to zoom out and avoid moving the image. Turn off Blur for the Home Screen. See New project → Wallpaper alignment tips." : "Your collage was saved to Photos."
                } else {
                    #if targetEnvironment(macCatalyst)
                    if saveFile {
                        fileImage = DesktopImage(data: data)
                        saveImage = true
                        return
                    }
                    #endif
                    removeExportedFiles()
                    let url = FileManager.default.temporaryDirectory.appending(path: "LotsOfFrames-\(UUID().uuidString.prefix(8)).\(jpeg ? "jpg" : "png")")
                    try await Task.detached { try data.write(to: url, options: .atomic) }.value
                    sharedExportURL = url
                    share = ShareFile(url: url)
                }
            } catch { studio.message = "Export failed. \(error.localizedDescription)" }
        }
    }
}

extension EditorView {
    /// Deletes shared export files once the share sheet closes.
    fileprivate func removeExportedFiles() {
        if let url = sharedExportURL { try? FileManager.default.removeItem(at: url) }
        sharedExportURL = nil
    }
}

func counted(_ count: Int, _ noun: String) -> String { "\(count) \(noun)\(count == 1 ? "" : "s")" }

func paintBinding(_ binding: Binding<Paint>) -> Binding<Color> {
    Binding(get: { binding.wrappedValue.color }, set: { binding.wrappedValue = Paint($0) })
}
struct ActivitySheet: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> UIActivityViewController { UIActivityViewController(activityItems: [url], applicationActivities: nil) }
    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
