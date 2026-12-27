import SwiftUI
import PhotosUI

struct LayerInspector: View {
    @Binding var layer: CollageLayer
    let addingText: Bool
    @FocusState private var typing: Bool
    let collage: Collage
    @State private var tab = Tab.layout
    @State private var replacement: PhotosPickerItem?
    @State private var loadingPhoto = false
    @AppStorage("inspectorPreviewExpanded") private var previewExpanded = true
    @State private var showCollage = false
    @State private var enlarged = false
    @State private var photoError: String?
    private enum Tab: String, CaseIterable { case border = "Frame", object = "Sticker", layout = "Layout", crop = "Crop", text = "Text", arrange = "Arrange" }
    let bringForward: () -> Void
    let sendBackward: () -> Void
    let delete: () -> Void
    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let wide = size.width >= 680 && size.width > size.height
            let layout = wide ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
            let controlsWidth = min(410, max(340, size.width * 0.39))
            let previewHeight = min(size.height * 0.45, max(100, size.height - 270))
            layout {
                if previewExpanded {
                    VStack(spacing: 0) {
                        previewToolbar
                        preview
                    }
                    .frame(height: wide || enlarged ? nil : previewHeight)
                    .frame(maxWidth: .infinity, maxHeight: wide || enlarged ? .infinity : nil)
                    Divider()
                }
                VStack(spacing: 0) {
                    if !previewExpanded {
                        Button { previewExpanded = true } label: {
                            Label("Show previews", systemImage: "eye").frame(maxWidth: .infinity, minHeight: 40)
                        }
                    }
                    settings
                }
                .frame(width: wide && previewExpanded ? controlsWidth : nil)
                .frame(width: enlarged ? 0 : nil, height: enlarged ? 0 : nil)
                .clipped().opacity(enlarged ? 0 : 1)
                .allowsHitTesting(!enlarged).accessibilityHidden(enlarged)
            }
        }
        .onChange(of: tab) { _, newTab in
            showCollage = newTab == .layout || newTab == .arrange
        }
        .background(StudioDesign.workspace)
        .onAppear { tab = layer.object != nil ? .object : layer.isPhoto ? .border : .text }
        .onChange(of: replacement) { _, item in
            guard let item else { return }
            let id = layer.id
            loadingPhoto = true
            Task { @MainActor in
                defer { loadingPhoto = false; replacement = nil }
                do {
                    guard let raw = try await item.loadTransferable(type: Data.self), let data = try? await ImagePipeline.load(raw) else {
                        photoError = "This photo could not be loaded. Check that it is available in iCloud and try again."; return
                    }
                    guard layer.id == id else { return }
                    layer.photo = data
                    let ratio = layer.crop?.fixedRatio; layer.crop = PhotoCrop(); layer.crop?.fixedRatio = ratio
                } catch { photoError = error.localizedDescription }
            }
        }
        .interactiveDismissDisabled(loadingPhoto)
        .preference(key: PhotoLoadingPreference.self, value: loadingPhoto)
        .alert("Photo import", isPresented: Binding(get: { photoError != nil }, set: { if !$0 { photoError = nil } })) {
            Button("OK") { photoError = nil }
        } message: { Text(photoError ?? "") }
    }
    private var previewToolbar: some View {
        HStack(spacing: 6) {
            if !enlarged {
                Button {
                    previewExpanded = false
                } label: {
                    Image(systemName: "eye.slash").frame(width: 44, height: 44)
                }.accessibilityLabel("Hide previews")
            }
            Spacer(minLength: 0)
            Picker("Preview", selection: $showCollage) {
                Text("Item").tag(false)
                Text("Collage").tag(true)
            }.pickerStyle(.segmented).labelsHidden().frame(maxWidth: 240)
            Spacer(minLength: 0)
            Button {
                typing = false
                enlarged.toggle()
            } label: {
                Image(systemName: enlarged ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                    .frame(width: 44, height: 44)
            }.accessibilityLabel(enlarged ? "Restore controls" : "Expand preview")
        }.buttonStyle(.plain).padding(.horizontal, 8)
    }

    private var detailSurface: Color {
        let ink = layer.textColor
        let brightness = 0.2126 * ink.red + 0.7152 * ink.green + 0.0722 * ink.blue
        return !layer.isPhoto && brightness > 0.6 ? Color(white: 0.17) : Color(white: 0.97)
    }

    private var preview: some View {
        ZStack {
            if showCollage {
                CanvasView(collage: .constant(collage), selected: .constant(nil), editing: false, focusedLayer: layer.id)
                    .allowsHitTesting(false)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Collage preview")
                    .shadow(color: .black.opacity(0.12), radius: 5, y: 2)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                Group {
                    if tab == .crop, let image = DecodedImages.image(layer.photo, key: layer.id.uuidString) {
                        VStack(spacing: 4) {
                            GeometryReader { proxy in
                                PhotoCropPreview(image: image, crop: Binding(get: { layer.crop ?? PhotoCrop() }, set: { layer.crop = $0 }),
                                    oval: layer.borderStyle == .beadedOval, previewWidth: proxy.size.width,
                                    previewHeight: proxy.size.height)
                                    .frame(maxHeight: .infinity)
                            }
                            Text("Drag to crop · Use Zoom to resize").font(.caption).foregroundStyle(.secondary)
                        }.padding(8)
                    } else {
                        LayerDetailPreview(layer: layer, canvasRatio: collage.canvasRatio)
                    }
                }
                .background(detailSurface)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .accessibilityIdentifier("selectedLayerDetail")
            }
        }
        .padding(.horizontal, 12).padding(.bottom, 10)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("pinnedPreview")
    }
    private var settings: some View {
        VStack(spacing: 0) {
            if layer.isPhoto {
                HStack {
                    PhotosPicker(selection: $replacement, matching: .images) {
                        Label(loadingPhoto ? "Loading…" : layer.photo == nil ? "Choose photo" : "Replace photo", systemImage: "photo.badge.plus")
                    }.disabled(loadingPhoto).accessibilityIdentifier("replacePhoto")
                    Spacer()
                }.font(.caption).padding(.horizontal, 20).padding(.vertical, 8)
            }
            #if targetEnvironment(macCatalyst)
            Picker("Edit", selection: $tab) {
                ForEach(layer.isPhoto ? [Tab.border, .crop, .layout, .arrange] : layer.isText ? [Tab.text, .layout, .arrange] : [Tab.object, .layout, .arrange], id: \.self) { item in
                    Text(item.rawValue).tag(item)
                }
            }.pickerStyle(.segmented).labelsHidden().padding(.horizontal, 18).padding(.vertical, 10)
            #else
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(layer.isPhoto ? [Tab.border, .crop, .layout, .arrange] : layer.isText ? [Tab.text, .layout, .arrange] : [Tab.object, .layout, .arrange], id: \.self) { item in
                        Button { tab = item } label: {
                            Text(item.rawValue).font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 17).padding(.vertical, 10)
                                .background(tab == item ? Color.accentColor : Color(.secondarySystemGroupedBackground), in: Capsule())
                                .foregroundStyle(tab == item ? .white : .primary)
                        }.accessibilityIdentifier("inspector" + item.rawValue)
                    }
                }.padding(.horizontal, 16).padding(.vertical, 10)
            }
            #endif
            Form {
                if tab == .crop, let image = DecodedImages.image(layer.photo, key: layer.id.uuidString) {
                    Section("Zoom & crop") {
                        PhotoCropEditor(image: image, crop: Binding(get: { layer.crop ?? PhotoCrop() }, set: { layer.crop = $0 })).controls
                    }
                }
            if tab == .object {
                Section("Appearance") {
                    if layer.object == .emoji {
                        TextField("Emoji", text: $layer.text).accessibilityIdentifier("objectEmoji")
                    } else {
                        ColorPicker("Sticker color", selection: paintBinding($layer.textColor))
                        if layer.object?.isShape == true {
                            Toggle("Outline only", isOn: Binding(get: { layer.objectOutline ?? false }, set: { layer.objectOutline = $0 }))
                        }
                    }
                    adjustment("Sticker size", value: Binding(get: { layer.width }, set: { width in
                        var updated = layer; updated.resize(by: width / updated.width); layer = updated
                    }), range: 0.12...1.5, multiplier: 100, suffix: "%")
                    Text("Size changes the width and height together to keep the sticker’s proportions.").font(.caption).foregroundStyle(.secondary)
                    if let object = layer.object, (layer.objectStretch ?? 1) != (object.layer().objectStretch ?? 1) {
                        Button("Restore original proportions") { layer.objectStretch = object.layer().objectStretch }
                    }
                    adjustment("Opacity", value: Binding(get: { layer.objectOpacity ?? 1 }, set: { layer.objectOpacity = $0 }), range: 0.1...1, multiplier: 100, suffix: "%")
                    Button("Delete sticker", systemImage: "trash", role: .destructive, action: delete)
                }
            }
            if tab == .text {
                Section("Your words") {
                    Picker("Text style", selection: Binding(get: { layer.textKind ?? .plain }, set: { layer.textKind = $0 })) {
                        ForEach(TextKind.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }.accessibilityIdentifier("textKind")
                    TextField("Type your caption", text: $layer.text, axis: .vertical)
                        .lineLimit(2...6).focused($typing).accessibilityIdentifier("layerText")
                        .onAppear { if addingText && layer.text.isEmpty { typing = true } }
                    if layer.textKind == .quote || layer.textKind == .verse {
                        TextField(layer.textKind == .verse ? "Reference (e.g. Psalm 46:10)" : "Author or source", text: textReference.text, axis: .vertical)
                            .lineLimit(1...3).accessibilityIdentifier("textReference")
                    }
                    Picker("Text alignment", selection: Binding(get: { layer.textAlignment ?? .center }, set: { layer.textAlignment = $0 })) {
                        ForEach(LayerTextAlignment.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }.pickerStyle(.segmented).accessibilityIdentifier("textAlignment")
                    NavigationLink {
                        FontLibrary(selection: $layer.typeface)
                    } label: {
                        HStack {
                            Text("Font")
                            Spacer()
                            Text(layer.typeface.rawValue).font(layer.typeface.font(size: 18)).foregroundStyle(.secondary)
                        }
                    }.accessibilityIdentifier("fontPicker")
                    Toggle("Bold", isOn: $layer.bold)
                    if layer.captionPaper != nil {
                        ColorPicker("Text card color", selection: Binding(get: { layer.captionPaper?.color ?? .white }, set: { layer.captionPaper = Paint($0) }))
                    }
                    adjustment("Font size", value: $layer.fontSize, range: 16...200)
                    Text("Resize the text box to wrap the words. Its height adjusts automatically; font size changes only here.").font(.caption).foregroundStyle(.secondary)
                    adjustment("Line spacing", value: Binding(get: { layer.lineSpacing ?? 0 }, set: { layer.lineSpacing = $0 }), range: 0...80)
                    Toggle("Fit text to box", isOn: Binding(get: { layer.fitText ?? false }, set: { layer.fitText = $0; if layer.textBoxHeight == nil { layer.textBoxHeight = 0.3 } }))
                    if layer.fitText == true {
                        adjustment("Box height", value: Binding(get: { layer.textBoxHeight ?? 0.3 }, set: { layer.textBoxHeight = $0 }), range: 0.08...1, multiplier: 100, suffix: "%")
                    }
                    if layer.textOverflows(canvasRatio: collage.canvasRatio) {
                        Label("Text extends beyond the canvas. Move it, widen the box, or use Fit text to box.", systemImage: "exclamationmark.triangle")
                            .font(.caption).foregroundStyle(.orange).accessibilityIdentifier("textOverflowWarning")
                    }
                    ColorPicker("Text color", selection: paintBinding($layer.textColor))
                    adjustment("Text box opacity", value: Binding(get: { layer.textOpacity ?? 1 }, set: { layer.textOpacity = $0 }), range: 0...1, multiplier: 100, suffix: "%")
                    if !addingText {
                        Button("Delete text box", systemImage: "trash", role: .destructive, action: delete)
                            .accessibilityIdentifier("deleteTextBox")
                    }
                }
                if layer.textKind == .quote || layer.textKind == .verse {
                    Section(layer.textKind == .verse ? "Reference" : "Author / reference") {
                        adjustment("Reference size", value: textReference.scale, range: 0.2...1, multiplier: 100, suffix: "%")
                        ColorPicker("Reference color", selection: Binding(get: { (layer.reference?.color ?? layer.textColor).color }, set: { textReference.wrappedValue.color = Paint($0) }))
                        Toggle("Italic reference", isOn: textReference.italic)
                        Toggle("Leading dash", isOn: textReference.leadingDash)
                        adjustment("Gap above reference", value: textReference.spacing, range: 0...1.5, multiplier: 100, suffix: "%")
                        Text("The reference scales with your text. Leave it blank to hide it.").font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            if tab == .layout {
            Section("Size & position") {
                // Change the box width without changing the chosen font size.
                adjustment(layer.object != nil ? "Sticker size" : layer.isPhoto ? "Photo size" : "Text box width", value: Binding(get: { layer.width }, set: { width in
                    var updated = layer; updated.resize(by: width / updated.width); layer = updated
                }), range: 0.12...1.5, multiplier: 100, suffix: "%")
                adjustment("Rotation", value: $layer.angle, range: -180...180, suffix: "°")
                adjustment("Horizontal", value: $layer.x, range: 0...1, multiplier: 100, suffix: "%")
                adjustment("Vertical", value: $layer.y, range: 0...1, multiplier: 100, suffix: "%")
                Button("Center on canvas") { layer.x = 0.5; layer.y = 0.5 }
            }
            }
            if tab == .border {
                Section("Frame") {
                    framePreviews("Simple", styles: PhotoBorderStyle.allCases.filter { !$0.isPictureFrame && !$0.isDecorative })
                    framePreviews("Picture frames", styles: PhotoBorderStyle.pictureFrames)
                    framePreviews("Decorative", styles: PhotoBorderStyle.decorativeFrames)
                    adjustment("Thickness", value: $layer.border, range: 0...60)
                    ColorPicker((layer.borderStyle?.isPictureFrame ?? false) ? "Mat color" : "Frame color", selection: paintBinding($layer.borderColor))
                    NavigationLink {
                        List { PhotoDecorationList(selection: $layer.photoAccent, color: (layer.accentColor ?? .peach).color) }
                            .navigationTitle("Photo decorations")
                    } label: {
                        HStack {
                            Text("Photo decoration")
                            Spacer()
                            PhotoDecorationPreview(accent: layer.photoAccent, color: (layer.accentColor ?? .peach).color)
                        }
                    }.accessibilityIdentifier("photoDecoration")
                    if layer.photoAccent != nil {
                        ColorPicker("Decoration color", selection: Binding(get: { (layer.accentColor ?? .peach).color }, set: { layer.accentColor = Paint($0) }))
                    }
                    adjustment("Rounded corners", value: $layer.corner, range: 0...100)
                }
            }
            if tab == .arrange {
            Section("Arrange") {
                Button("Bring to front", systemImage: "square.3.layers.3d.top.filled", action: bringForward)
                Button("Send to back", systemImage: "square.3.layers.3d.bottom.filled", action: sendBackward)
                if !addingText { Button("Delete layer", systemImage: "trash", role: .destructive, action: delete) }
            }
            }
            }.scrollDismissesKeyboard(.interactively)
        }
    }
    private var textReference: Binding<TextReference> {
        Binding(get: { layer.reference ?? TextReference() }, set: { layer.reference = $0 })
    }
    private func framePreviews(_ title: String, styles: [PhotoBorderStyle]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.subheadline.weight(.semibold))
            ScrollView(.horizontal, showsIndicators: true) {
                HStack(spacing: 10) {
                    ForEach(styles, id: \.self) { style in
                        Button { chooseBorder(style) } label: {
                            VStack(spacing: 6) {
                                FramedPhoto(image: SlotPlaceholder.image, layer: sampleLayer(style), width: 48, unit: 0.25)
                                    .frame(width: 78, height: 78)
                                    .background(Color(.systemGray5), in: RoundedRectangle(cornerRadius: 6))
                                Text(style.rawValue).font(.caption2).lineLimit(2).frame(height: 30)
                            }.frame(width: 88).padding(4)
                                .background((layer.borderStyle ?? .solid) == style ? Color.accentColor.opacity(0.15) : .clear, in: RoundedRectangle(cornerRadius: 8))
                        }.buttonStyle(.plain).accessibilityIdentifier("frame-" + style.rawValue)
                            .accessibilityLabel(style.rawValue)
                            .accessibilityAddTraits((layer.borderStyle ?? .solid) == style ? .isSelected : [])
                    }
                }.padding(.bottom, 4)
            }
        }
    }
    private func sampleLayer(_ style: PhotoBorderStyle) -> CollageLayer {
        var sample = CollageLayer()
        sample.borderStyle = style
        sample.border = style.isDecorative || style.isPictureFrame ? 40 : 24
        sample.borderColor = style.isDecorative ? .ink : .white
        sample.corner = 0
        return sample
    }
    private func chooseBorder(_ style: PhotoBorderStyle) {
        let wasFrame = layer.borderStyle?.isPictureFrame ?? false
        let wasDecorative = layer.borderStyle?.isDecorative ?? false
        layer.borderStyle = style
        if style.isDecorative && !wasDecorative { layer.border = max(30, layer.border); layer.borderColor = .ink; layer.corner = 0 }
        if style.isPictureFrame && !wasFrame {
            layer.border = max(36, layer.border)
            layer.corner = 0
        } else if style != .none && layer.border == 0 { layer.border = 10 }
    }
    private func adjustment(_ title: String, value: Binding<Double>, range: ClosedRange<Double>, multiplier: Double = 1, suffix: String = "") -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack { Text(title); Spacer(); Text("\(Int(value.wrappedValue * multiplier))\(suffix)").monospacedDigit().foregroundStyle(.secondary) }
            Slider(value: value, in: range).accessibilityLabel(title)
        }
    }
}


/// Edits stay local until Done, including photo replacement and layer order.
struct LayerEditingSession: View {
    @State private var draft: Collage
    @State private var photoLoading = false
    let id: UUID
    @State private var original: Collage
    let commit: (Collage, Collage, UUID) -> Void
    let cancel: () -> Void
    let addingText: Bool
    init(collage: Collage, id: UUID, addingText: Bool = false, commit: @escaping (Collage, Collage, UUID) -> Void, cancel: @escaping () -> Void) {
        self.addingText = addingText
        _draft = State(initialValue: collage)
        _original = State(initialValue: collage)
        self.id = id; self.commit = commit; self.cancel = cancel
    }
    var body: some View {
        Group {
            if let layer = draft.layers.first(where: { $0.id == id }) {
                LayerInspector(layer: Binding(get: { draft.layers.first(where: { $0.id == id }) ?? layer }, set: { value in
                    if let index = draft.layers.firstIndex(where: { $0.id == id }) { draft.layers[index] = value }
                }), addingText: addingText, collage: draft, bringForward: { move(toFront: true) }, sendBackward: { move(toFront: false) }, delete: {
                    draft.layers.removeAll { $0.id == id }
                })
            } else {
                ContentUnavailableView("Layer removed", systemImage: "trash", description: Text("Choose Done to delete it, or Cancel to discard these edits."))
            }
        }
        .onPreferenceChange(PhotoLoadingPreference.self) { photoLoading = $0 }
        .interactiveDismissDisabled()
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel", action: cancel).accessibilityIdentifier("cancelLayerEdits")
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(addingText ? "Add" : "Done") { commit(original, draft, id) }.bold()
                    .disabled(photoLoading || (addingText && !draft.layers.contains {
                        $0.id == id && !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    }))
            }
        }
    }
    private func move(toFront: Bool) {
        guard let index = draft.layers.firstIndex(where: { $0.id == id }) else { return }
        let layer = draft.layers.remove(at: index)
        draft.layers.insert(layer, at: toFront ? draft.layers.count : 0)
    }
}


struct LayerDetailPreview: View {
    let layer: CollageLayer
    var canvasRatio: Double = 1
    @State private var naturalSize = CGSize(width: 600, height: 600)
    private var upright: CollageLayer {
        var copy = layer
        copy.angle = 0
        return copy
    }
    var body: some View {
        GeometryReader { geometry in
            let scale = min(max(1, geometry.size.width - 12) / max(1, naturalSize.width),
                            max(1, geometry.size.height - 12) / max(1, naturalSize.height))
            LayerView(layer: .constant(upright), canvas: CGSize(width: 1000, height: 1000 / canvasRatio), selected: false, editing: false, select: {})
                .fixedSize()
                .padding(layer.photoAccent == nil ? 0 : 32)
                .onGeometryChange(for: CGSize.self) { $0.size } action: { naturalSize = $0 }
                .scaleEffect(scale)
                .frame(width: geometry.size.width, height: geometry.size.height)
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Zoomed preview of selected layer")
    }
}

struct FontLibrary: View {
    @Binding var selection: Typeface
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        List(Typeface.allCases, id: \.self) { typeface in
            Button {
                selection = typeface
                dismiss()
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(typeface.rawValue).font(.caption).foregroundStyle(.secondary)
                        Text("Make something personal.").font(typeface.font(size: 22)).foregroundStyle(.primary)
                    }.padding(.vertical, 6)
                    Spacer()
                    if selection == typeface { Image(systemName: "checkmark").foregroundStyle(Color.accentColor) }
                }.contentShape(Rectangle())
            }.buttonStyle(.plain)
                .accessibilityLabel(typeface.rawValue)
                .accessibilityAddTraits(selection == typeface ? [.isSelected] : [])
        }.navigationTitle("Fonts").navigationBarTitleDisplayMode(.inline)
    }
}

struct PhotoLoadingPreference: PreferenceKey {
    static var defaultValue = false
    static func reduce(value: inout Bool, nextValue: () -> Bool) { value = value || nextValue() }
}
