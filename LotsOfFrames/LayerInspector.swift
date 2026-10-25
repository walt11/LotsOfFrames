import SwiftUI
import PhotosUI

struct LayerInspector: View {
    @Binding var layer: CollageLayer
    let collage: Collage
    @State private var tab = Tab.layout
    @State private var replacement: PhotosPickerItem?
    @State private var loadingPhoto = false
    @State private var photoError: String?
    private enum Tab: String, CaseIterable { case border = "Frame", object = "Sticker", layout = "Layout", crop = "Crop", text = "Text", arrange = "Arrange" }
    let bringForward: () -> Void
    let sendBackward: () -> Void
    let delete: () -> Void
    var body: some View {
        GeometryReader { geometry in
            if geometry.size.width > geometry.size.height {
                HStack(spacing: 0) {
                    preview.frame(width: geometry.size.width * 0.46)
                    settings
                }
            } else {
                VStack(spacing: 0) {
                    preview.frame(height: max(140, geometry.size.height * 0.43))
                    settings
                }
            }
        }
        .background(Color(.systemGroupedBackground))
        .onAppear { if layer.object != nil { tab = .object } else if layer.isPhoto { tab = .border } else if !layer.isPhoto { tab = .text } }
        .onChange(of: replacement) { _, item in
            guard let item else { return }
            let id = layer.id
            loadingPhoto = true
            Task { @MainActor in
                defer { loadingPhoto = false; replacement = nil }
                do {
                    guard let raw = try await item.loadTransferable(type: Data.self), let image = UIImage(data: raw), let data = image.importData() else {
                        photoError = "This photo could not be loaded. Check that it is available in iCloud and try again."; return
                    }
                    guard layer.id == id else { return }
                    layer.photo = data
                    let ratio = layer.crop?.fixedRatio; layer.crop = PhotoCrop(); layer.crop?.fixedRatio = ratio
                } catch { photoError = error.localizedDescription }
            }
        }
        .interactiveDismissDisabled(loadingPhoto)
        .alert("Photo import", isPresented: Binding(get: { photoError != nil }, set: { if !$0 { photoError = nil } })) {
            Button("OK") { photoError = nil }
        } message: { Text(photoError ?? "") }
    }
    private var preview: some View {
        GeometryReader { geometry in
            let paneWidth = max(1, (geometry.size.width - 44) / 2)
            let paneHeight = max(1, geometry.size.height - 52)
            HStack(alignment: .top, spacing: 12) {
                VStack(spacing: 8) {
                    CanvasView(collage: .constant(collage), selected: .constant(nil), editing: false, focusedLayer: layer.id)
                        .frame(width: min(paneWidth, paneHeight * collage.canvasRatio))
                        .frame(width: paneWidth, height: paneHeight)
                    Text("Collage").font(.caption).foregroundStyle(.secondary)
                }
                VStack(spacing: 8) {
                    Group {
                        if tab == .crop, let data = layer.photo, let image = UIImage(data: data) {
                            PhotoCropPreview(image: image, crop: Binding(get: { layer.crop ?? PhotoCrop() }, set: { layer.crop = $0 }),
                                oval: layer.borderStyle == .beadedOval, previewWidth: max(1, paneWidth - 16), previewHeight: max(1, paneHeight - 16))
                        } else {
                            LayerDetailPreview(layer: layer)
                        }
                    }
                    .frame(width: paneWidth, height: paneHeight)
                    .background(Color(.systemGray4), in: RoundedRectangle(cornerRadius: 12))
                    .clipped()
                    .accessibilityIdentifier("selectedLayerDetail")
                    Text(tab == .crop ? "Pinch & drag to crop" : "Detail · upright")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 16).padding(.top, 12)
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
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
                    if layer.isLocked { Label("Fixed frame", systemImage: "lock.fill").foregroundStyle(.secondary) }
                }.font(.caption).padding(.horizontal, 20).padding(.vertical, 8)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Tab.allCases.filter { item in
                        if layer.object != nil { return item == .object || item == .layout || item == .arrange }
                        if item == .object { return false }
                        if layer.isLocked { return item == .border || (item == .crop && layer.photo != nil) }
                        return layer.isPhoto ? item != .text : item != .crop && item != .border
                    }, id: \.self) { item in
                        Button { tab = item } label: {
                            Text(item.rawValue).font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 17).padding(.vertical, 10)
                                .background(tab == item ? Color.accentColor : Color(.secondarySystemGroupedBackground), in: Capsule())
                                .foregroundStyle(tab == item ? .white : .primary)
                        }.accessibilityIdentifier("inspector" + item.rawValue)
                    }
                }.padding(.horizontal, 16).padding(.vertical, 10)
            }
            Form {
                if tab == .crop, let data = layer.photo, let image = UIImage(data: data) {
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
                        adjustment("Height", value: Binding(get: { layer.objectStretch ?? 1 }, set: { layer.objectStretch = $0 }), range: 0.15...2, multiplier: 100, suffix: "%")
                    }
                    adjustment("Opacity", value: Binding(get: { layer.objectOpacity ?? 1 }, set: { layer.objectOpacity = $0 }), range: 0.1...1, multiplier: 100, suffix: "%")
                    Button("Delete sticker", systemImage: "trash", role: .destructive, action: delete)
                }
            }
            if tab == .text {
                Section("Your words") {
                    TextField("Text", text: $layer.text, axis: .vertical).lineLimit(2...6).accessibilityIdentifier("layerText")
                    Picker("Font", selection: $layer.typeface) { ForEach(Typeface.allCases, id: \.self) { Text($0.rawValue).tag($0) } }
                    Toggle("Bold", isOn: $layer.bold)
                    if layer.captionPaper != nil {
                        ColorPicker("Text card color", selection: Binding(get: { layer.captionPaper?.color ?? .white }, set: { layer.captionPaper = Paint($0) }))
                    }
                    adjustment("Font size", value: $layer.fontSize, range: 16...200)
                    ColorPicker("Text color", selection: paintBinding($layer.textColor))
                    Button("Delete text box", systemImage: "trash", role: .destructive, action: delete)
                        .accessibilityIdentifier("deleteTextBox")
                }
            }
            if tab == .layout {
            Section("Size & position") {
                adjustment(layer.object != nil ? "Sticker size" : layer.isPhoto ? "Photo size" : "Text box width", value: $layer.width, range: 0.12...1.5, multiplier: 100, suffix: "%")
                adjustment("Rotation", value: $layer.angle, range: -180...180, suffix: "°")
                adjustment("Horizontal", value: $layer.x, range: 0...1, multiplier: 100, suffix: "%")
                adjustment("Vertical", value: $layer.y, range: 0...1, multiplier: 100, suffix: "%")
                Button("Center on canvas") { layer.x = 0.5; layer.y = 0.5 }
            }
            }
            if tab == .border {
                Section("Frame") {
                    if !layer.isLocked {
                    framePreviews("Simple", styles: PhotoBorderStyle.allCases.filter { !$0.isPictureFrame && !$0.isDecorative })
                    framePreviews("Picture frames", styles: PhotoBorderStyle.pictureFrames)
                    framePreviews("Decorative", styles: PhotoBorderStyle.decorativeFrames)
                    adjustment("Thickness", value: $layer.border, range: 0...60)
                    }
                    if layer.isLocked { Text("Frame placement and shape are fixed. Choose a color or crop the photo inside.").font(.caption).foregroundStyle(.secondary) }
                    ColorPicker((layer.borderStyle?.isPictureFrame ?? false) ? "Mat color" : "Frame color", selection: paintBinding($layer.borderColor))
                    if !layer.isLocked {
                        Picker("Photo decoration", selection: $layer.photoAccent) {
                            Text("None").tag(nil as PhotoAccent?)
                            ForEach(PhotoAccent.allCases, id: \.self) { Text($0.rawValue.capitalized).tag(Optional($0)) }
                        }.accessibilityIdentifier("photoDecoration")
                    }
                    if layer.photoAccent != nil {
                        ColorPicker("Tape / pin / clip color", selection: Binding(get: { (layer.accentColor ?? .peach).color }, set: { layer.accentColor = Paint($0) }))
                    }
                    if !layer.isLocked { adjustment("Rounded corners", value: $layer.corner, range: 0...100) }
                }
            }
            if tab == .arrange {
            Section("Arrange") {
                Button("Bring to front", systemImage: "square.3.layers.3d.top.filled", action: bringForward)
                Button("Send to back", systemImage: "square.3.layers.3d.bottom.filled", action: sendBackward)
                Button("Delete layer", systemImage: "trash", role: .destructive, action: delete)
            }
            }
            }.scrollDismissesKeyboard(.interactively)
        }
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
    let id: UUID
    let commit: (Collage) -> Void
    let cancel: () -> Void
    init(collage: Collage, id: UUID, commit: @escaping (Collage) -> Void, cancel: @escaping () -> Void) {
        _draft = State(initialValue: collage)
        self.id = id; self.commit = commit; self.cancel = cancel
    }
    var body: some View {
        Group {
            if let layer = draft.layers.first(where: { $0.id == id }) {
                LayerInspector(layer: Binding(get: { draft.layers.first(where: { $0.id == id }) ?? layer }, set: { value in
                    if let index = draft.layers.firstIndex(where: { $0.id == id }) { draft.layers[index] = value }
                }), collage: draft, bringForward: { move(toFront: true) }, sendBackward: { move(toFront: false) }, delete: {
                    draft.layers.removeAll { $0.id == id }
                })
            } else {
                ContentUnavailableView("Layer removed", systemImage: "trash", description: Text("Tap Done to delete it, or Cancel to keep it and discard these edits."))
            }
        }
        .interactiveDismissDisabled()
        .toolbar {
            ToolbarItemGroup(placement: .confirmationAction) {
                Button("Cancel", action: cancel).accessibilityIdentifier("cancelLayerEdits")
                Button("Done") { commit(draft) }.bold()
            }
        }
    }
    private func move(toFront: Bool) {
        guard let index = draft.layers.firstIndex(where: { $0.id == id }), !draft.layers[index].isLocked else { return }
        let layer = draft.layers.remove(at: index)
        draft.layers.insert(layer, at: toFront ? draft.layers.count : 0)
    }
}


struct LayerDetailPreview: View {
    let layer: CollageLayer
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
            LayerView(layer: .constant(upright), canvas: CGSize(width: 1000, height: 1000), selected: false, editing: false, select: {})
                .fixedSize()
                .padding(32)
                .onGeometryChange(for: CGSize.self) { $0.size } action: { naturalSize = $0 }
                .scaleEffect(scale)
                .frame(width: geometry.size.width, height: geometry.size.height)
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Zoomed preview of selected layer")
    }
}
