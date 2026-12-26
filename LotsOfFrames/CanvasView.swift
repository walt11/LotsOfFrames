import SwiftUI

struct CanvasView: View {
    @Binding var collage: Collage
    @Binding var selected: UUID?
    var editing = true
    var focusedLayer: UUID? = nil
    var showGrid = false
    var selection: Set<UUID> = []
    var editLayer: (() -> Void)? = nil
    /// Called when a gesture starts so it becomes its own undo step.
    var beginEdit: (() -> Void)? = nil
    var endEdit: (() -> Void)? = nil
    var choosePhoto: ((UUID) -> Void)? = nil
    @State private var snapGuides = SnapGuides()
    @State private var pinchStart: CollageLayer?
    @State private var rotationStart: CollageLayer?
    @Environment(\.exportRendering) private var exporting
    private var selectedIndex: Int? { collage.layers.firstIndex { $0.id == selected } }
    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            ZStack {
                background
                    .overlay {
                        if editing, let guide = collage.homeScreenGuide, guide.visible,
                           let image = DecodedImages.image(guide.screenshot, key: "guide") {
                            ZStack {
                                Color.white
                                Image(uiImage:image).resizable().opacity(guide.opacity)
                            }.allowsHitTesting(false)
                        }
                    }
                    .overlay { if !(editing && collage.homeScreenGuide?.visible == true), collage.backdrop == .color, let texture = collage.paperTexture { PaperTextureView(texture: texture).allowsHitTesting(false) } }
                    .saturation(focusedLayer == nil ? 1 : 0)
                    .overlay { if focusedLayer != nil { Color.gray.opacity(0.65).allowsHitTesting(false) } }
                    .contentShape(Rectangle())
                    .onTapGesture { if editing { selected = nil } }
                    // Pinch or twist on empty canvas to resize or rotate the selected layer, which helps with small stickers.
                    .gesture(MagnifyGesture().onChanged { value in
                        guard let index = selectedIndex else { return }
                        if pinchStart == nil { pinchStart = collage.layers[index]; beginEdit?() }
                        guard let start = pinchStart, start.id == selected else { return }
                        var updated = start; updated.resize(by: value.magnification)
                        var value = collage.layers[index]; value.width = updated.width
                        collage.transformLayer(id: start.id, to: value, selection: selection)
                    }.onEnded { _ in pinchStart = nil; if rotationStart == nil { endEdit?() } }.simultaneously(with: RotateGesture().onChanged { value in
                        guard let index = selectedIndex else { return }
                        if rotationStart == nil { rotationStart = collage.layers[index]; if pinchStart == nil { beginEdit?() } }
                        guard let start = rotationStart, start.id == selected else { return }
                        var updated = collage.layers[index]; updated.angle = start.angle + value.rotation.degrees
                        collage.transformLayer(id: start.id, to: updated, selection: selection)
                    }.onEnded { _ in rotationStart = nil; if pinchStart == nil { endEdit?() } }), including: editing && selected != nil ? .all : .none)
                ForEach($collage.layers) { $layer in
                    LayerView(layer: transformBinding(layer), canvas: size, selected: editing && (selected == layer.id || selection.contains(layer.id)), editing: editing, edit: editLayer, beginEdit: beginEdit, endEdit: endEdit, snap: { snapGuides = $0 }) {
                        selected = layer.id
                    }
                    .saturation(focusedLayer == nil || focusedLayer == layer.id ? 1 : 0)
                    .opacity(focusedLayer == nil || focusedLayer == layer.id ? 1 : 0.22)
                    .overlay {
                        if editing, layer.isPhoto, layer.photo == nil, let choosePhoto {
                            Button { choosePhoto(layer.id) } label: {
                                if layer.emptyFrameColor != nil {
                                    Image(systemName: "photo.badge.plus")
                                        .font(.system(size: 17, weight: .medium))
                                        .foregroundStyle(.white.opacity(0.85))
                                        #if targetEnvironment(macCatalyst)
                                        .frame(width: 26, height: 26)
                                        #else
                                        .frame(width: 44, height: 44)
                                        #endif
                                        .contentShape(Rectangle())
                                } else {
                                    ViewThatFits(in: .horizontal) {
                                        Label("Choose photo", systemImage: "photo.badge.plus")
                                        Image(systemName: "photo.badge.plus")
                                    }
                                    .font(.system(size: 12, weight: .semibold))
                                    .padding(.horizontal, 8).frame(minHeight: 44)
                                    .foregroundStyle(.white)
                                    .background(StudioDesign.accent, in: Capsule())
                                }
                            }
                            .buttonStyle(.plain)
                            .frame(maxWidth: max(44, size.width * layer.width * 0.85))
                            .accessibilityLabel("Choose photo for empty frame")
                        }
                    }
                    .position(x: size.width * layer.x, y: size.height * layer.y)
                }

            }
            .frame(width: size.width, height: size.height)
            .overlay {
                if editing && (snapGuides.vertical || snapGuides.horizontal) {
                    Path { path in
                        if snapGuides.vertical { path.move(to: CGPoint(x: size.width / 2, y: 0)); path.addLine(to: CGPoint(x: size.width / 2, y: size.height)) }
                        if snapGuides.horizontal { path.move(to: CGPoint(x: 0, y: size.height / 2)); path.addLine(to: CGPoint(x: size.width, y: size.height / 2)) }
                    }
                    .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
                    .allowsHitTesting(false).accessibilityHidden(true)
                }
            }
            .sensoryFeedback(.alignment, trigger: snapGuides) { _, new in new.vertical || new.horizontal }
            .overlay {
                if editing && showGrid {
                    CanvasAlignmentGrid()
                        .stroke(.black.opacity(0.25), lineWidth: 1.5)
                        .overlay { CanvasAlignmentGrid().stroke(.white.opacity(0.65), lineWidth: 0.5) }
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .coordinateSpace(name: "collageCanvas")
            .clipped()
        }
        .aspectRatio(collage.canvasRatio, contentMode: .fit)
        .onChange(of: selected) { _, _ in pinchStart = nil; rotationStart = nil }
        .allowsHitTesting(editing)
    }
    private func transformBinding(_ original: CollageLayer) -> Binding<CollageLayer> {
        Binding(get: { collage.layers.first { $0.id == original.id } ?? original }, set: { value in
            collage.transformLayer(id: original.id, to: value, selection: selection)
        })
    }
    @ViewBuilder private var background: some View {
        switch collage.backdrop {
        case .designs: WallpaperDesignView(design: WallpaperDesign.find(collage.wallpaperDesign), base: collage.primary.color, accent: collage.secondary.color)
        case .color: collage.primary.color
        case .gradient: LinearGradient(colors: [collage.primary.color, collage.secondary.color], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .photo:
            GeometryReader { proxy in
                if let data = collage.backgroundPhoto {
                    PhotoSurface(data: data, key: "background", pixels: exporting ? collage.backgroundRenderPixels : 1200, asynchronous: editing) { image in CroppedPhoto(image: image, crop: {
                        var crop = collage.backgroundCrop ?? PhotoCrop(); crop.fixedRatio = collage.canvasRatio; return crop
                    }(), width: proxy.size.width).frame(width: proxy.size.width, height: proxy.size.height).clipped() }
                } else { collage.primary.color }
            }
        }
    }
}

struct LayerView: View {
    @Binding var layer: CollageLayer
    let canvas: CGSize
    let selected: Bool
    let editing: Bool
    var edit: (() -> Void)? = nil
    /// Reports which center lines the layer is snapped to while it is dragged.
    var beginEdit: (() -> Void)? = nil
    var endEdit: (() -> Void)? = nil
    var snap: ((SnapGuides) -> Void)? = nil
    let select: () -> Void
    @State private var manipulationStart: CollageLayer?
    @State private var manipulation = Manipulation.move
    @State private var measuredSize: CGSize = .zero
    @State private var startSize: CGSize = .zero
    // The same bounds drive drawing and hit testing. Keep a clear center for dragging.
    #if targetEnvironment(macCatalyst)
    private let handleRadius: CGFloat = 11
    private var handlePadding: CGFloat { handleRadius }
    #else
    private let handleRadius: CGFloat = 22
    private var handlePadding: CGFloat {
        let size = manipulationStart == nil ? measuredSize : startSize
        return layer.isText || min(size.width, size.height) < 94 ? 44 : 0
    }
    #endif
    private var handleX: CGFloat { measuredSize.width / 2 + handlePadding - handleRadius }
    private var handleY: CGFloat { measuredSize.height / 2 + handlePadding - handleRadius }
    @State private var pinchOriginal: CollageLayer?
    @GestureState private var rotation: Angle = .zero
    private enum Manipulation { case move, resize, rotate }
    private var unit: CGFloat { canvas.width / 1000 }
    @Environment(\.exportRendering) private var exporting
    var body: some View {
        content
            .padding(3)
            .onGeometryChange(for: CGSize.self) { $0.size } action: { measuredSize = $0 }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(layer.object != nil ? layer.displayName : layer.isPhoto && layer.photo == nil ? "Empty photo frame" : layer.isPhoto ? "Photo layer" : layer.text)
            .accessibilityValue("Position \(Int(layer.x * 100)), \(Int(layer.y * 100)); size \(Int(layer.width * 100)); rotation \(Int(layer.angle))")
            .accessibilityHint("Drag to move. Double tap to edit. Select to show resize and rotate handles.")
            .accessibilityAddTraits(.isButton)
            .accessibilityAddTraits(selected ? .isSelected : [])
            .accessibilityAction(named: "Select") { if editing { select() } }
            // Matches the hint: activating a layer with VoiceOver opens its editor.
            .accessibilityAction { if editing { select(); edit?() } }
            .padding(selected ? handlePadding : 0)
            .overlay {
                if selected {
                    RoundedRectangle(cornerRadius: 4).stroke(StudioDesign.accent, lineWidth: 1.5)
                        #if targetEnvironment(macCatalyst)
                        .padding(handleRadius)
                        #endif
                        .overlay(alignment: .topLeading) {
                            if edit != nil { handleIcon("pencil").accessibilityLabel("Edit selected layer") }
                        }
                        .overlay(alignment: .bottomTrailing) {
                            handleIcon(layer.isText ? "arrow.left.and.right" : "arrow.up.left.and.arrow.down.right").accessibilityLabel("Resize selected layer")
                        }
                        .overlay(alignment: .topTrailing) {
                            handleIcon("arrow.clockwise").accessibilityLabel("Rotate selected layer")
                        }
                        .allowsHitTesting(false)
                }
            }
            // Set the hit area before rotating so taps and corner handles follow the rotated layer.
            .contentShape(Rectangle().inset(by: selected && handlePadding == 0 ? -22 : 0))
            .rotationEffect(.degrees(layer.angle) + rotation)
            // Single taps select immediately; a double tap still opens the editor.
            .gesture(SpatialTapGesture(coordinateSpace: .named("collageCanvas")).onEnded { value in
                guard editing else { return }
                let point = localPoint(value.location, for: layer)
                if selected && near(point, x: -handleX, y: -handleY) { edit?() }
                else if !selected { select() }
            }.simultaneously(with: SpatialTapGesture(count: 2, coordinateSpace: .named("collageCanvas")).onEnded { _ in
                if editing { select(); edit?() }
            }))
            .simultaneousGesture(moveGesture, including: editing ? .all : .none)
            .simultaneousGesture(MagnifyGesture()
                .onChanged { value in
                    if pinchOriginal == nil { pinchOriginal = layer; beginEdit?(); if !selected { select() } }
                    guard var updated = pinchOriginal else { return }
                    updated.resize(by: value.magnification); layer.width = updated.width
                }
                .onEnded { _ in pinchOriginal = nil; endEdit?() }, including: editing ? .all : .none)
            .simultaneousGesture(RotateGesture()
                .updating($rotation) { value, state, _ in state = value.rotation }
                .onChanged { _ in if !selected { select() } }
                .onEnded { beginEdit?(); layer.angle += $0.rotation.degrees; endEdit?() }, including: editing ? .all : .none)
    }
    private func localPoint(_ point: CGPoint, for original: CollageLayer) -> CGPoint {
        let x = point.x - original.x * canvas.width, y = point.y - original.y * canvas.height
        let angle = original.angle * .pi / 180
        return CGPoint(x: x * cos(angle) + y * sin(angle), y: -x * sin(angle) + y * cos(angle))
    }
    private func near(_ point: CGPoint, x: CGFloat, y: CGFloat) -> Bool {
        abs(point.x - x) <= handleRadius && abs(point.y - y) <= handleRadius
    }
    private var moveGesture: some Gesture {
        DragGesture(minimumDistance: 2, coordinateSpace: .named("collageCanvas"))
            .onChanged { value in
                if manipulationStart == nil {
                    manipulationStart = layer; startSize = measuredSize; manipulation = .move
                    beginEdit?()
                    let point = localPoint(value.startLocation, for: layer)
                    if selected && near(point, x: handleX, y: handleY) { manipulation = .resize }
                    else if selected && near(point, x: handleX, y: -handleY) { manipulation = .rotate }
                    select()
                }
                guard let original = manipulationStart else { return }
                var updated = original
                switch manipulation {
                case .move:
                    updated.x += value.translation.width / canvas.width
                    updated.y += value.translation.height / canvas.height
                    updated.constrain()
                    // Snap to the canvas center lines within a few points.
                    var guides = SnapGuides()
                    if abs(updated.x - 0.5) * canvas.width < 6 { updated.x = 0.5; guides.vertical = true }
                    if abs(updated.y - 0.5) * canvas.height < 6 { updated.y = 0.5; guides.horizontal = true }
                    snap?(guides)
                    layer.x = updated.x; layer.y = updated.y
                case .resize:
                    let angle = original.angle * .pi / 180
                    let vx = startSize.width / 2 * cos(angle) - startSize.height / 2 * sin(angle)
                    let vy = startSize.width / 2 * sin(angle) + startSize.height / 2 * cos(angle)
                    let localDX = value.translation.width * cos(angle) + value.translation.height * sin(angle)
                    let factor = original.isText
                        ? max(0.1, 1 + 2 * localDX / max(1, startSize.width))
                        : max(0.1, 1 + (value.translation.width * vx + value.translation.height * vy) / max(1, vx * vx + vy * vy))
                    updated.resize(by: factor)
                    layer.width = updated.width; layer.fontSize = updated.fontSize
                case .rotate:
                    let cx = original.x * canvas.width, cy = original.y * canvas.height
                    let start = atan2(value.startLocation.y - cy, value.startLocation.x - cx)
                    let end = atan2(value.location.y - cy, value.location.x - cx)
                    layer.angle = original.angle + (end - start) * 180 / .pi
                }
            }.onEnded { _ in manipulationStart = nil; snap?(SnapGuides()); endEdit?() }
    }
    private func handleIcon(_ symbol: String) -> some View {
        #if targetEnvironment(macCatalyst)
        Image(systemName: symbol).font(.system(size: 10, weight: .semibold))
            .foregroundStyle(.white).frame(width: 19, height: 19)
            .background(StudioDesign.accent, in: Circle())
            .overlay(Circle().stroke(.white, lineWidth: 1))
            .frame(width: handleRadius * 2, height: handleRadius * 2)
        #else
        Image(systemName: symbol).font(.system(size: 13, weight: .bold))
            .foregroundStyle(.white).frame(width: 28, height: 28)
            .background(Color.accentColor, in: Circle())
            .overlay(Circle().stroke(.white, lineWidth: 2))
            .frame(width: 44, height: 44).contentShape(Rectangle())
        #endif
    }
    @ViewBuilder private var content: some View {
        if layer.isPhoto, layer.photo == nil, let color = layer.emptyFrameColor, let ratio = layer.crop?.fixedRatio, ratio > 0 {
            color.color.frame(width: canvas.width * layer.width, height: canvas.width * layer.width / ratio)
        } else if layer.isPhoto {
            PhotoSurface(data: layer.photo, key: layer.id.uuidString, pixels: exporting ? layer.renderPixels(canvasWidth: canvas.width) : 1200, asynchronous: editing) { image in
                FramedPhoto(image: image, layer: layer, width: canvas.width * layer.width, unit: unit)
            }
        } else if layer.object != nil {
            CollageObjectView(layer: layer, width: canvas.width * layer.width)
        } else {
            TextBoxContent(layer: layer, canvasRatio: canvas.width / max(1, canvas.height))
                .fixedSize(horizontal: true, vertical: true)
                .scaleEffect(unit)
                .frame(width: canvas.width * layer.width, height: layer.textHeight(canvasRatio: canvas.width / max(1, canvas.height)) * unit)

        }
    }
}

struct SnapGuides: Equatable {
    var vertical = false
    var horizontal = false
}

struct CroppedPhoto: View {
    let image: UIImage
    let crop: PhotoCrop
    let width: CGFloat
    var body: some View {
        let geometry = crop.geometry(image: image.size, width: width)
        Image(uiImage: image).resizable()
            .frame(width: geometry.image.width, height: geometry.image.height)
            .offset(geometry.offset)
            .frame(width: geometry.frame.width, height: geometry.frame.height)
            .clipped()
    }
}

struct FramedPhoto: View {
    let image: UIImage
    let layer: CollageLayer
    let width: CGFloat
    let unit: CGFloat
    private var style: PhotoBorderStyle { layer.borderStyle ?? .solid }
    private var thickness: CGFloat { style == .none ? 0 : layer.border * unit }
    var body: some View {
        CroppedPhoto(image: image, crop: layer.crop ?? PhotoCrop(), width: width)
            .clipShape(PhotoOpening(oval: style == .beadedOval, corner: layer.corner * unit))
            .padding(thickness)
            .padding(.bottom, style == .instant ? thickness * 2 : 0)
            .background {
                let shape = RoundedRectangle(cornerRadius: layer.corner * unit + thickness)
                let color = layer.borderColor.color
                if thickness > 0 {
                    switch style {
                    case .none: EmptyView()
                    case .solid, .instant: shape.fill(color)
                    case .tornPaper: TornPaper().fill(color)
                    case .dashed:
                        shape.strokeBorder(color, style: StrokeStyle(lineWidth: thickness, dash: [thickness * 3, thickness * 2]))
                    case .dotted:
                        shape.strokeBorder(color, style: StrokeStyle(lineWidth: thickness, lineCap: .round, dash: [0, thickness * 2]))
                    case .double:
                        shape.strokeBorder(color, lineWidth: thickness / 3)
                        shape.inset(by: thickness * 2 / 3).strokeBorder(color, lineWidth: thickness / 3)
                    case .oak, .walnut, .gold, .silver, .galleryBlack, .galleryWhite:
                        PictureFrameMoulding(style: style, thickness: thickness, corner: layer.corner * unit, mat: color)
                    case .scalloped, .looped, .beadedOval, .ornate, .artDeco, .postage, .woven, .braided:
                        DecorativeFrame(style: style, color: color, thickness: thickness)
                    }
                }
            }
            .shadow(color: .black.opacity(layer.photoAccent == nil ? 0 : 0.18), radius: 5 * unit, x: 1 * unit, y: 5 * unit)
            .overlay {
                if let accent = layer.photoAccent {
                    PhotoAccentView(accent: accent, color: (layer.accentColor ?? .peach).color, unit: unit)
                }
            }
    }
}

struct PhotoOpening: Shape {
    var oval: Bool
    var corner: CGFloat
    func path(in rect: CGRect) -> Path {
        oval ? Path(ellipseIn: rect) : Path(roundedRect: rect, cornerRadius: corner)
    }
}
enum SlotPlaceholder {
    static let image: UIImage = {
        let format = UIGraphicsImageRendererFormat(); format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: 300, height: 300), format: format).image { context in
            UIColor(red: 0.86, green: 0.87, blue: 0.82, alpha: 1).setFill()
            context.fill(CGRect(x: 0, y: 0, width: 300, height: 300))
            let symbol = UIImage(systemName: "photo")?.withTintColor(UIColor(white: 0.45, alpha: 0.5), renderingMode: .alwaysOriginal)
            symbol?.draw(in: CGRect(x: 112, y: 120, width: 76, height: 60))
        }
    }()
}


// Editor-only alignment guide; equal spacing adapts to every canvas aspect ratio.
private struct CanvasAlignmentGrid: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let spacing = min(rect.width, rect.height) / 12
        guard spacing > 0 else { return path }
        for x in stride(from: rect.midX, to: rect.maxX, by: spacing) {
            for position in Set([x, rect.maxX - x + rect.minX]) {
                path.move(to: CGPoint(x: position, y: rect.minY))
                path.addLine(to: CGPoint(x: position, y: rect.maxY))
            }
        }
        for y in stride(from: rect.midY, to: rect.maxY, by: spacing) {
            for position in Set([y, rect.maxY - y + rect.minY]) {
                path.move(to: CGPoint(x: rect.minX, y: position))
                path.addLine(to: CGPoint(x: rect.maxX, y: position))
            }
        }
        return path
    }
}

/// The same text layout is used on canvas, in previews, and during export.
struct TextBoxContent: View {
    let layer: CollageLayer
    let canvasRatio: Double
    var unit: Double = 1
    var body: some View {
        let size = layer.fittedFontSize(canvasRatio: canvasRatio)
        VStack(alignment: (layer.textAlignment ?? .center).horizontal, spacing: size * unit * (layer.reference?.spacing ?? 0.3)) {
            Text(layer.text.isEmpty ? " " : layer.text)
                .font(layer.typeface.font(size: size * unit, bold: layer.bold))
                .foregroundStyle(layer.textColor.color)
            if let kind = layer.textKind, kind != .plain, let reference = layer.reference, !reference.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text((reference.leadingDash ? "— " : "") + reference.text)
                    .font(layer.typeface.font(size: size * unit * reference.scale))
                    .italic(reference.italic).foregroundStyle((reference.color ?? layer.textColor).color)
            }
        }
        .lineSpacing((layer.lineSpacing ?? 0) * unit)
        .multilineTextAlignment((layer.textAlignment ?? .center).textAlignment)
        .frame(width: max(1, (1000 * layer.width - (layer.captionPaper == nil ? 0 : 32)) * unit), alignment: (layer.textAlignment ?? .center).frameAlignment)
        .fixedSize(horizontal: false, vertical: true)
        .padding(layer.captionPaper == nil ? 0 : 16 * unit)
        .frame(height: layer.fitText == true ? (layer.textBoxHeight ?? 0.3) * 1000 / canvasRatio * unit : nil, alignment: .top)
        .background(layer.captionPaper?.color ?? .clear)
        .opacity(layer.textOpacity ?? 1)
    }
}
