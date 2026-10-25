import SwiftUI

struct CanvasView: View {
    @Binding var collage: Collage
    @Binding var selected: UUID?
    var editing = true
    var focusedLayer: UUID? = nil
    var showGrid = false
    var editLayer: (() -> Void)? = nil
    /// Called when a gesture starts so it becomes its own undo step.
    var beginEdit: (() -> Void)? = nil
    var choosePhoto: ((UUID) -> Void)? = nil
    @State private var snapGuides = SnapGuides()
    @State private var pinchStart: CollageLayer?
    @State private var rotationStart: CollageLayer?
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
                        collage.layers[index].width = updated.width; collage.layers[index].fontSize = updated.fontSize
                    }.onEnded { _ in pinchStart = nil }.simultaneously(with: RotateGesture().onChanged { value in
                        guard let index = selectedIndex else { return }
                        if rotationStart == nil { rotationStart = collage.layers[index]; if pinchStart == nil { beginEdit?() } }
                        guard let start = rotationStart, start.id == selected else { return }
                        collage.layers[index].angle = start.angle + value.rotation.degrees
                    }.onEnded { _ in rotationStart = nil }), including: editing && selected != nil ? .all : .none)
                ForEach($collage.layers) { $layer in
                    LayerView(layer: $layer, canvas: size, selected: editing && selected == layer.id, editing: editing, edit: editLayer, beginEdit: beginEdit, snap: { snapGuides = $0 }) {
                        selected = layer.id
                    }
                    .saturation(focusedLayer == nil || focusedLayer == layer.id ? 1 : 0)
                    .opacity(focusedLayer == nil || focusedLayer == layer.id ? 1 : 0.22)
                    .overlay {
                        if editing, layer.isPhoto, layer.photo == nil, let choosePhoto {
                        Button { choosePhoto(layer.id) } label: {
                            ViewThatFits(in: .horizontal) {
                                Label("Choose photo", systemImage: "photo.badge.plus")
                                Image(systemName: "photo.badge.plus")
                            }
                            .font(.system(size: 12, weight: .semibold))
                            .padding(.horizontal, 8).frame(minHeight: 32)
                            .foregroundStyle(.white)
                            .background(Color(red: 0.60, green: 0.22, blue: 0.12), in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .frame(maxWidth: max(32, size.width * layer.width * 0.85))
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
    @ViewBuilder private var background: some View {
        switch collage.backdrop {
        case .color: collage.primary.color
        case .gradient: LinearGradient(colors: [collage.primary.color, collage.secondary.color], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .photo:
            GeometryReader { proxy in
                if let image = DecodedImages.image(collage.backgroundPhoto, key: "background") {
                    Image(uiImage: image).resizable().scaledToFill().frame(width: proxy.size.width, height: proxy.size.height).clipped()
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
    var snap: ((SnapGuides) -> Void)? = nil
    let select: () -> Void
    @State private var manipulationStart: CollageLayer?
    @State private var manipulation = Manipulation.move
    @State private var measuredSize: CGSize = .zero
    @State private var startSize: CGSize = .zero
    @GestureState private var zoom: CGFloat = 1
    @GestureState private var rotation: Angle = .zero
    private enum Manipulation { case move, resize, rotate }
    private var unit: CGFloat { canvas.width / 1000 }
    var body: some View {
        content
            .padding(3)
            .onGeometryChange(for: CGSize.self) { $0.size } action: { measuredSize = $0 }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(layer.object != nil ? layer.displayName : layer.isPhoto && layer.photo == nil ? "Empty photo frame" : layer.isPhoto ? "Photo layer" : layer.text)
            .accessibilityValue("Position \(Int(layer.x * 100)), \(Int(layer.y * 100)); size \(Int(layer.width * 100)); rotation \(Int(layer.angle))")
            .accessibilityHint("Drag to move. Double tap to edit. Select to show resize and rotate handles.")
            .accessibilityAddTraits(.isButton)
            // Matches the hint: activating a layer with VoiceOver opens its editor.
            .accessibilityAction { if editing { select(); edit?() } }
            .overlay {
                if selected {
                    RoundedRectangle(cornerRadius: 4).stroke(Color.accentColor, lineWidth: 1.5)
                        .overlay(alignment: .topLeading) {
                            if edit != nil { handleIcon("pencil").accessibilityLabel("Edit selected layer").offset(x: -22, y: -22) }
                        }
                        .overlay(alignment: .bottomTrailing) {
                            handleIcon("arrow.up.left.and.arrow.down.right").accessibilityLabel("Resize selected layer").offset(x: 22, y: 22)
                        }
                        .overlay(alignment: .topTrailing) {
                            handleIcon("arrow.clockwise").accessibilityLabel("Rotate selected layer").offset(x: 22, y: -22)
                        }
                        .allowsHitTesting(false)
                }
            }
            // Set the hit area before rotating so taps and corner handles follow the rotated layer.
            .contentShape(Rectangle().inset(by: selected ? -22 : 0))
            .scaleEffect(zoom)
            .rotationEffect(.degrees(layer.angle) + rotation)
            // Single taps select immediately; a double tap still opens the editor.
            .gesture(SpatialTapGesture(coordinateSpace: .named("collageCanvas")).onEnded { value in
                guard editing else { return }
                let point = localPoint(value.location, for: layer)
                if selected && near(point, x: -measuredSize.width / 2, y: -measuredSize.height / 2) { edit?() }
                else if !selected { select() }
            }.simultaneously(with: SpatialTapGesture(count: 2, coordinateSpace: .named("collageCanvas")).onEnded { _ in
                if editing { select(); edit?() }
            }))
            .simultaneousGesture(moveGesture, including: editing ? .all : .none)
            .simultaneousGesture(MagnifyGesture()
                .updating($zoom) { value, state, _ in state = value.magnification }
                .onChanged { _ in if !selected { select() } }
                .onEnded { beginEdit?(); layer.resize(by: $0.magnification) }, including: editing ? .all : .none)
            .simultaneousGesture(RotateGesture()
                .updating($rotation) { value, state, _ in state = value.rotation }
                .onChanged { _ in if !selected { select() } }
                .onEnded { beginEdit?(); layer.angle += $0.rotation.degrees }, including: editing ? .all : .none)
    }
    private func localPoint(_ point: CGPoint, for original: CollageLayer) -> CGPoint {
        let x = point.x - original.x * canvas.width, y = point.y - original.y * canvas.height
        let angle = original.angle * .pi / 180
        return CGPoint(x: x * cos(angle) + y * sin(angle), y: -x * sin(angle) + y * cos(angle))
    }
    private func near(_ point: CGPoint, x: CGFloat, y: CGFloat) -> Bool {
        abs(point.x - x) <= 24 && abs(point.y - y) <= 24
    }
    private var moveGesture: some Gesture {
        DragGesture(minimumDistance: 2, coordinateSpace: .named("collageCanvas"))
            .onChanged { value in
                if manipulationStart == nil {
                    manipulationStart = layer; startSize = measuredSize; manipulation = .move
                    beginEdit?()
                    let point = localPoint(value.startLocation, for: layer)
                    if selected && near(point, x: startSize.width / 2, y: startSize.height / 2) { manipulation = .resize }
                    else if selected && near(point, x: startSize.width / 2, y: -startSize.height / 2) { manipulation = .rotate }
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
                    let factor = max(0.1, 1 + (value.translation.width * vx + value.translation.height * vy) / max(1, vx * vx + vy * vy))
                    updated.resize(by: factor)
                    layer.width = updated.width; layer.fontSize = updated.fontSize
                case .rotate:
                    let cx = original.x * canvas.width, cy = original.y * canvas.height
                    let start = atan2(value.startLocation.y - cy, value.startLocation.x - cx)
                    let end = atan2(value.location.y - cy, value.location.x - cx)
                    layer.angle = original.angle + (end - start) * 180 / .pi
                }
            }.onEnded { _ in manipulationStart = nil; snap?(SnapGuides()) }
    }
    private func handleIcon(_ symbol: String) -> some View {
        Image(systemName: symbol).font(.system(size: 13, weight: .bold))
            .foregroundStyle(.white).frame(width: 28, height: 28)
            .background(Color.accentColor, in: Circle())
            .overlay(Circle().stroke(.white, lineWidth: 2))
            .frame(width: 44, height: 44).contentShape(Rectangle())
    }
    @ViewBuilder private var content: some View {
        if layer.isPhoto {
            let image = DecodedImages.image(layer.photo, key: layer.id.uuidString) ?? SlotPlaceholder.image
            FramedPhoto(image: image, layer: layer, width: canvas.width * layer.width, unit: unit)
        } else if layer.object != nil {
            CollageObjectView(layer: layer, width: canvas.width * layer.width)
        } else {
            Text(layer.text.isEmpty ? " " : layer.text)
                .font(.system(size: layer.fontSize * unit, weight: layer.bold ? .bold : .regular, design: layer.typeface.design))
                .foregroundStyle(layer.textColor.color)
                .multilineTextAlignment(.center)
                .frame(width: canvas.width * layer.width)
                .fixedSize(horizontal: false, vertical: true)
                .padding(layer.captionPaper == nil ? 0 : 16 * unit)
                .background(layer.captionPaper?.color ?? .clear)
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
