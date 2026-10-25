import SwiftUI
import PhotosUI
import Photos

struct EditorView: View {
    @StateObject private var studio: Studio
    @Environment(\.dismiss) private var dismiss
    init(project: CollageProject? = nil) {
        _studio = StateObject(wrappedValue: Studio(project: project))
    }
    @Environment(\.scenePhase) private var scenePhase
    @State private var photoItems: [PhotosPickerItem] = []
    @State private var choosingFramePhoto = false
    @State private var framePhotoItem: PhotosPickerItem?
    @State private var framePhotoTarget: UUID?
    @State private var backgroundItem: PhotosPickerItem?
    @State private var sheet: Panel?
    @State private var importing = false
    @State private var exporting = false
    @State private var share: ShareFile?
    @State private var sharedExportURL: URL?
    @State private var pendingText: CollageLayer?
    @AppStorage("showCanvasGrid") private var showCanvasGrid = false
    @State private var fullScreenCanvas = false
    @State private var showPositionSliders = false
    @State private var reset = false
    @State private var namingTemplate = false
    @State private var templateName = ""
    @AppStorage("exportJPEG") private var exportJPEG = false
    /// Set when an export was requested while frames are still empty; true means Save to Photos.
    @State private var emptyFrameExport: Bool?
    enum Panel: String, Identifiable { case background, canvas, decorations, selection, layers, templates, objects, homeGuide; var id: String { rawValue } }
    struct ShareFile: Identifiable { let id = UUID(); let url: URL }
    private let paper = Color(red: 0.97, green: 0.96, blue: 0.93)
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if !fullScreenCanvas { header }
                GeometryReader { proxy in
                    // Full screen drops the side margins so the canvas grows on iPhone too.
                    let margin: CGFloat = fullScreenCanvas ? 8 : 36
                    let canvasWidth = max(1, min(proxy.size.width - margin, fullScreenCanvas ? proxy.size.width : 650, (proxy.size.height - 90) * studio.collage.canvasRatio))
                    VStack(spacing: 10) {
                        HStack(spacing: 4) {
                            if !fullScreenCanvas && canvasWidth > 360 { Label("YOUR CANVAS", systemImage: "square.dashed").font(.system(size: 10, weight: .semibold, design: .monospaced)).tracking(2).lineLimit(1).minimumScaleFactor(0.7) }
                            Button { fullScreenCanvas.toggle() } label: {
                                Image(systemName: fullScreenCanvas ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right").frame(width: 40, height: 36)
                            }.accessibilityLabel(fullScreenCanvas ? "Exit full screen" : "Full screen canvas")
                            Button { showCanvasGrid.toggle() } label: {
                                Image(systemName: "grid")
                                    .frame(width: 40, height: 36)
                                    .foregroundStyle(showCanvasGrid ? Color.accentColor : Color.secondary)
                                    .background(showCanvasGrid ? Color.accentColor.opacity(0.12) : Color.clear, in: RoundedRectangle(cornerRadius: 8))
                            }
                            .accessibilityLabel(showCanvasGrid ? "Hide grid lines" : "Show grid lines")
                            .accessibilityValue(showCanvasGrid ? "On" : "Off")
                            .help("Toggle alignment grid")
                            wallpaperToggle
                            if fullScreenCanvas {
                                Button { studio.undo() } label: { Image(systemName: "arrow.uturn.backward") }.disabled(studio.undoHistory.isEmpty).accessibilityLabel("Undo")
                                Button { studio.redo() } label: { Image(systemName: "arrow.uturn.forward") }.disabled(studio.redoHistory.isEmpty).accessibilityLabel("Redo")
                            }
                            Spacer()
                            Menu {
                                Button("Canvas size…", systemImage: "aspectratio") { sheet = .canvas }
                                Button("Templates…", systemImage: "square.grid.2x2") { sheet = .templates }
                                Button("Home Screen screenshot…", systemImage: "iphone") { sheet = .homeGuide }
                            } label: {
                                Label("Canvas", systemImage: "slider.horizontal.3").font(.caption)
                            }.accessibilityLabel("Canvas settings")
                        }.foregroundStyle(.secondary).frame(width: canvasWidth)
                        ZStack {
                            CanvasView(collage: $studio.collage, selected: $studio.selected, showGrid: showCanvasGrid, editLayer: { sheet = .selection }, beginEdit: studio.beginEdit, choosePhoto: { id in
                                framePhotoTarget = id; studio.selected = id; choosingFramePhoto = true
                            })
                            if studio.collage.layers.isEmpty && studio.collage.homeScreenGuide == nil {
                                VStack(spacing: 12) {
                                    Image(systemName: "photo.on.rectangle.angled").font(.system(size: 36, weight: .ultraLight))
                                    Text("A little of everything.\nAll in one place.")
                                        .font(.system(size: 28, weight: .regular, design: .serif)).multilineTextAlignment(.center)
                                    Text("ADD PHOTOS TO MAKE IT YOURS").font(.system(size: 9, weight: .medium, design: .monospaced)).tracking(1.5)
                                }.foregroundStyle(Color(red: 0.35, green: 0.29, blue: 0.24)).allowsHitTesting(false)
                            }
                        }
                        .aspectRatio(studio.collage.canvasRatio, contentMode: .fit)
                        .frame(width: canvasWidth)
                        .shadow(color: .black.opacity(0.10), radius: 18, y: 8)
                        HStack(spacing: 6) {
                            Image(systemName: "hand.draw")
                            Text(studio.selected == nil ? "Tap to select · double-tap to edit" : "Drag to move · use corner handles to resize & rotate")
                        }.font(.system(size: 11)).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.7).frame(width: canvasWidth)
                        Spacer(minLength: 0)
                    }.padding(.horizontal, margin / 2).padding(.top, 10).frame(maxWidth: .infinity)
                }
                if !fullScreenCanvas { controls }
            }
            .background(paper.ignoresSafeArea())
            .preferredColorScheme(.light)
            .toolbar(.hidden, for: .navigationBar)
            .sheet(item: $sheet) { panel in
                NavigationStack {
                    Group {
                        switch panel {
                        case .homeGuide: HomeGuideEditor(collage:$studio.collage) { guide in
                            studio.replaceCanvas { $0.applyHomeGuide(guide) }
                        }
                        case .background: backgroundPanel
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
                    .navigationTitle(panel == .decorations ? "Photo decorations" : panel == .homeGuide ? "Home Screen screenshot" : panel == .canvas ? "Canvas size" : panel == .background ? "Backgrounds" : panel == .layers ? "Your layers" : panel == .templates ? "Templates" : panel == .objects ? "Add stickers" : "Edit layer")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar { if panel != .selection { ToolbarItem(placement: .confirmationAction) { Button("Done") { sheet = nil } } } }
                }.presentationDetents((panel == .selection || panel == .templates || panel == .objects || panel == .homeGuide || panel == .decorations) ? [.large] : [.medium, .large])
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
                Button("Cancel", role: .cancel) { emptyFrameExport = nil }
            } message: { Text("Empty frames are left out of the exported image. Your project keeps them so you can fill them later.") }
            .alert("LotsOfFrames", isPresented: Binding(get: { studio.message != nil }, set: { if !$0 { studio.message = nil } })) {
                Button("OK") { studio.message = nil }
            } message: { Text(studio.message ?? "") }
            .alert("Reset to a blank slate?", isPresented: $reset) {
                Button("Reset canvas", role: .destructive) { studio.resetCanvas() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Removes all photos, text, decorations, and the background from this draft. Keeps your canvas dimensions and saved templates. Use Undo to restore this draft.")
            }
            .onChange(of: pendingText) { _, value in
                if value != nil { sheet = .selection }
            }
            .onChange(of: photoItems) { _, items in
                guard !items.isEmpty else { return }
                Task { await importPhotos(items) }
            }
            .onChange(of: backgroundItem) { _, item in
                guard let item else { return }
                Task {
                    importing = true
                    defer { importing = false; backgroundItem = nil }
                    do {
                        let data = try await imageData(item)
                        studio.collage.backgroundPhoto = data; studio.collage.backdrop = .photo
                    } catch { studio.message = error.localizedDescription }
                }
            }
            .onChange(of: studio.collage) { _, _ in studio.scheduleSave() }
            .onDisappear { studio.save(final: true) }
            .onChange(of: scenePhase) { _, phase in if phase != .active { studio.save(final: true) } }
        }
    }
    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 1) {
                Button { if studio.save(final: true) { dismiss() } } label: {
                    Label("Projects", systemImage: "chevron.left")
                        .font(.caption.weight(.semibold)).frame(minHeight: 28)
                }.accessibilityLabel("Projects")
                Text("LotsOfFrames").font(.system(size: 25, weight: .regular, design: .serif)).tracking(-1).lineLimit(1).minimumScaleFactor(0.65)
            }
            Spacer()
            Button { studio.undo() } label: { Image(systemName: "arrow.uturn.backward").frame(width: 36, height: 44) }
                .disabled(studio.undoHistory.isEmpty).accessibilityLabel("Undo")
            Button { studio.redo() } label: { Image(systemName: "arrow.uturn.forward").frame(width: 36, height: 44) }
                .disabled(studio.redoHistory.isEmpty).accessibilityLabel("Redo")
            Menu {
                Button("Share image", systemImage: "square.and.arrow.up") { export(saveToPhotos: false) }
                Button("Save to Photos", systemImage: "square.and.arrow.down") { export(saveToPhotos: true) }
                Picker("File format", selection: $exportJPEG) {
                    Text("PNG · best quality").tag(false)
                    Text("JPEG · smaller file").tag(true)
                }.pickerStyle(.menu)
                Divider()
                Button("Blank slate", systemImage: "arrow.counterclockwise", role: .destructive) { reset = true }
            } label: {
                HStack(spacing: 7) {
                    if exporting { ProgressView().tint(.white) } else { Image(systemName: "square.and.arrow.up") }
                    Text("Export").fontWeight(.semibold)
                }.font(.subheadline).padding(.horizontal, 17).padding(.vertical, 12).foregroundStyle(.white).background(Color.accentColor, in: Capsule())
            }.disabled(exporting || importing).accessibilityLabel("Export collage")
        }.padding(.horizontal, 26).padding(.top, 10).padding(.bottom, 18)
    }
    private var controls: some View {
        VStack(spacing: 2) {
            if let selectedLayer = studio.collage.layers.first(where: { $0.id == studio.selected }) {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { showPositionSliders.toggle() }
                } label: {
                    Image(systemName: showPositionSliders ? "chevron.down" : "chevron.up")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity).frame(height: 20)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(showPositionSliders ? "Hide position sliders" : "Show position sliders")
                .accessibilityValue(showPositionSliders ? "Expanded" : "Collapsed")
                HStack(spacing: 12) {
                    Text("Size").font(.caption)
                    Slider(value: Binding(get: {
                        studio.collage.layers.first(where: { $0.id == selectedLayer.id })?.width ?? selectedLayer.width
                    }, set: { width in
                        updateSelection { $0.resize(by: width / $0.width) }
                    }), in: 0.12...1.5).accessibilityLabel("Selected layer size")
                    Button("Delete", systemImage: "trash", role: .destructive) { studio.deleteSelected() }
                        .labelStyle(.iconOnly).accessibilityIdentifier("quickDelete")
                    Menu {
                        Button("To front", systemImage: "square.3.layers.3d.top.filled") { studio.moveSelected(toFront: true) }.accessibilityIdentifier("quickBringToFront")
                        Button("To back", systemImage: "square.3.layers.3d.bottom.filled") { studio.moveSelected(toFront: false) }.accessibilityIdentifier("quickSendToBack")
                        if selectedLayer.isPhoto {
                            Button("Decorate", systemImage: "paperclip") { sheet = .decorations }
                        }
                        Button("Center horizontally", systemImage: "arrow.left.and.right") { updateSelection { $0.x = 0.5 } }
                        Button("Center vertically", systemImage: "arrow.up.and.down") { updateSelection { $0.y = 0.5 } }
                        Button("Straighten") { updateSelection { $0.angle = 0 } }
                        Button("Duplicate") {
                            var copy = selectedLayer; copy.id = UUID(); copy.x += 0.03; copy.y += 0.03; copy.constrain()
                            studio.collage.layers.append(copy); studio.selected = copy.id
                        }
                    } label: { Image(systemName: "ellipsis.circle").frame(width: 36, height: 36) }
                    .accessibilityLabel("Selection actions")
                }.frame(height: 36)
                if showPositionSliders {
                    VStack(spacing: 2) {
                        positionSlider("Horizontal", keyPath: \.x, selectedLayer: selectedLayer)
                        positionSlider("Vertical", keyPath: \.y, selectedLayer: selectedLayer)
                    }
                }
                Divider()
            }
            if importing { ProgressView("Importing photo…").font(.caption) }
            HStack(spacing: 0) {
                PhotosPicker(selection: $photoItems, maxSelectionCount: nil, matching: .images) {
                    toolLabel("Photos", "photo.badge.plus")
                }.disabled(importing).accessibilityLabel("Add photos")
                Button {
                    pendingText = CollageLayer()
                } label: { toolLabel("Text", "textformat") }.accessibilityLabel("Add text")
                Button { sheet = .objects } label: { toolLabel("Stickers", "sparkles") }.accessibilityLabel("Add stickers")
                Button { sheet = .templates } label: { toolLabel("Templates", "square.grid.2x2") }
                Button { sheet = .background } label: { toolLabel("Backgrounds", "rectangle.fill") }
                    .accessibilityLabel("Backgrounds")

            }
            .buttonStyle(.plain)
            .foregroundStyle(Color.accentColor)
            .padding(.top, 8).padding(.bottom, 6)
        }.padding(.horizontal, 16).padding(.top, 2)
            // The bar's background reaches the screen edge while its buttons stay clear of the home indicator.
            .background(.background.opacity(0.85), ignoresSafeAreaEdges: .bottom)
            .overlay(alignment: .top) { Rectangle().fill(.black.opacity(0.06)).frame(height: 1) }
    }
    @ViewBuilder private var wallpaperToggle: some View {
        if studio.collage.homeScreenGuide != nil {
            Button { studio.collage.homeScreenGuide?.visible.toggle() } label: {
                Image(systemName: studio.collage.homeScreenGuide?.visible == true ? "iphone.slash" : "iphone")
                    .frame(width: 36, height: 40)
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
            Slider(value: position, in: 0...1)
                .accessibilityLabel("Selected layer \(title.lowercased()) position")
            Text("\(Int((position.wrappedValue * 100).rounded()))%")
                .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                .frame(width: 38, alignment: .trailing)
        }.frame(minHeight: 32)
    }
    private func updateSelection(_ update: (inout CollageLayer) -> Void) {
        guard let index = studio.collage.layers.firstIndex(where: { $0.id == studio.selected }) else { return }
        update(&studio.collage.layers[index])
    }
    private func setSelectedAccent(_ accent: PhotoAccent?) {
        guard let index = studio.collage.layers.firstIndex(where: { $0.id == studio.selected && $0.isPhoto }) else { return }
        studio.collage.layers[index].photoAccent = accent
    }
    private var templatesPanel: some View {
        VStack(spacing: 0) {
            Button("Save layout as template", systemImage: "square.and.arrow.down") {
                templateName = ""; namingTemplate = true
            }.padding().disabled(!studio.collage.layers.contains(where: \.isPhoto))
            TemplateGallery(apply: { template, size in
                let photos = studio.collage.layers.compactMap(\.photo)
                let guide = studio.collage.homeScreenGuide
                studio.replaceCanvas { collage in
                    collage = template.makeCollage(photos: photos, wallpaper: template.format == .wallpaper ? guide?.size ?? size : size)
                    if template.format == .wallpaper { collage.homeScreenGuide = guide }
                }
                studio.selected = nil; sheet = nil
            }, customTemplates: studio.customTemplates, deleteCustom: { studio.deleteTemplate(id: $0) }, hasContent: !studio.collage.layers.isEmpty,
               wallpaper: studio.collage.homeScreenGuide?.size ?? (studio.collage.format == .wallpaper ? studio.collage.wallpaper ?? .thisDevice : .thisDevice))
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
    private let backgroundPresets: [(Paint, Paint)] = [
        (.cream, .peach), (.peach, Paint(0.97, 0.89, 0.87)), (Paint(0.66, 0.76, 0.69), .cream),
        (Paint(0.65, 0.72, 0.85), Paint(0.97, 0.89, 0.87)), (.ink, Paint(0.36, 0.42, 0.40))
    ]
    private var canvasPanel: some View {
        Form {
            Section {
                Picker("Canvas", selection: canvasFormat) {
                    ForEach(CanvasFormat.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                if studio.collage.format == .wallpaper { WallpaperControls(size: canvasWallpaper) }
            } header: { Text("Canvas size") } footer: {
                Text("Frames keep their place on the canvas when the shape changes. Use Undo to go back.")
            }
        }
    }
    private var backgroundPanel: some View {
        Form {
            Section {
                Picker("Background", selection: $studio.collage.backdrop) {
                    ForEach(Backdrop.allCases, id: \.self) { Text($0.rawValue.capitalized).tag($0) }
                }.pickerStyle(.segmented)
                if studio.collage.backdrop == .photo {
                    PhotosPicker(selection: $backgroundItem, matching: .images) { Label("Choose background photo", systemImage: "photo") }.disabled(importing)
                    Text("Your photo fills the canvas, with edges cropped to fit.").font(.caption).foregroundStyle(.secondary)
                } else {
                    ColorPicker("\(studio.collage.backdrop == .gradient ? "First" : "Background") color", selection: paintBinding($studio.collage.primary), supportsOpacity: false)
                    if studio.collage.backdrop == .gradient { ColorPicker("Second color", selection: paintBinding($studio.collage.secondary), supportsOpacity: false) }
                    HStack {
                        let gradient = studio.collage.backdrop == .gradient
                        ForEach(backgroundPresets.indices, id: \.self) { index in
                            let preset = backgroundPresets[index]
                            Button {
                                studio.collage.primary = preset.0
                                if gradient { studio.collage.secondary = preset.1 }
                            } label: {
                                Circle().fill(gradient ? AnyShapeStyle(LinearGradient(colors: [preset.0.color, preset.1.color], startPoint: .topLeading, endPoint: .bottomTrailing)) : AnyShapeStyle(preset.0.color))
                                    .frame(width: 36, height: 36).overlay(Circle().stroke(.gray.opacity(0.3)))
                            }.buttonStyle(.plain).accessibilityLabel("Color preset \(index + 1)")
                            if index < backgroundPresets.count - 1 { Spacer() }
                        }
                    }
                }
            }
            if studio.collage.backdrop == .color {
                Section("Paper") {
                    Picker("Texture", selection: Binding(get: { studio.collage.paperTexture ?? .plain }, set: { studio.collage.paperTexture = $0 })) {
                        ForEach(PaperTexture.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                }
            }

        }
    }
    private var editingCollage: Collage {
        var draft = studio.collage
        if let pendingText { draft.layers.append(pendingText) }
        return draft
    }
    @ViewBuilder private var selectionPanel: some View {
        if let selectedLayer = editingCollage.layers.first(where: { $0.id == (pendingText?.id ?? studio.selected) }) {
            LayerEditingSession(collage: editingCollage, id: selectedLayer.id, commit: { draft in
                studio.collage = draft
                studio.selected = draft.layers.contains(where: { $0.id == selectedLayer.id }) ? selectedLayer.id : nil
                sheet = nil; pendingText = nil
            }, cancel: { sheet = nil; pendingText = nil })

        } else { ContentUnavailableView("Select a layer", systemImage: "square.dashed", description: Text("Tap a photo or text box on your canvas.")) }
    }
    private var layersPanel: some View {
        List {
            Section {
                ForEach(studio.collage.layers.reversed()) { layer in
                    Button {
                        studio.selected = layer.id; sheet = .selection
                    } label: {
                        HStack(spacing: 12) {
                            if let image = DecodedImages.image(layer.photo, key: layer.id.uuidString) {
                                Image(uiImage: image).resizable().scaledToFill().frame(width: 40, height: 40).clipped().clipShape(RoundedRectangle(cornerRadius: 5))
                            } else if layer.object != nil {
                                CollageObjectView(layer: layer, width: 26).frame(width: 40, height: 40).clipped().background(.quaternary, in: RoundedRectangle(cornerRadius: 5))
                            } else { Image(systemName: layer.isPhoto ? "photo" : "textformat").frame(width: 40, height: 40).background(.quaternary, in: RoundedRectangle(cornerRadius: 5)) }
                            Text(layer.displayName).lineLimit(1).foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
                        }
                    }.swipeActions { Button("Delete", role: .destructive) { studio.selected = layer.id; studio.deleteSelected() } }
                }
            } footer: { Text("Frontmost layers appear first. Select a layer to change its order or appearance.") }
            if studio.collage.layers.isEmpty { Text("Add a photo or text to start your collage.").foregroundStyle(.secondary) }
        }
    }
    private func imageData(_ item: PhotosPickerItem) async throws -> Data {
        guard let raw = try await item.loadTransferable(type: Data.self), let image = UIImage(data: raw), let data = image.importData() else {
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
        exporting = true
        let snapshot = skipEmptyFrames ? studio.collage.withoutEmptyFrames : studio.collage
        let jpeg = exportJPEG
        Task { @MainActor in
            defer { exporting = false }
            // Let the progress indicator appear before the main-thread render starts.
            try? await Task.sleep(for: .milliseconds(60))
            let renderer = ImageRenderer(content: CanvasView(collage: .constant(snapshot), selected: .constant(nil), editing: false)
                .frame(width: snapshot.exportSize.width, height: snapshot.exportSize.height))
            renderer.scale = 1
            guard let image = renderer.uiImage, let data = jpeg ? image.jpegData(compressionQuality: 0.92) : image.pngData() else {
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
                    removeExportedFiles()
                    let url = FileManager.default.temporaryDirectory.appending(path: "LotsOfFrames-\(UUID().uuidString.prefix(8)).\(jpeg ? "jpg" : "png")")
                    try data.write(to: url, options: .atomic)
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
