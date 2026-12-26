import SwiftUI
import UIKit
import CryptoKit
import ImageIO

struct Paint: Codable, Equatable {
    var red: Double
    var green: Double
    var blue: Double
    var alpha: Double = 1
    var color: Color { Color(.sRGB, red: red, green: green, blue: blue, opacity: alpha) }
    init(_ r: Double, _ g: Double, _ b: Double) { red = r; green = g; blue = b }
    init(_ color: Color) {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(color).getRed(&r, green: &g, blue: &b, alpha: &a)
        red = r; green = g; blue = b; alpha = a
    }
    static let cream = Paint(0.98, 0.94, 0.86)
    static let peach = Paint(0.93, 0.65, 0.49)
    static let ink = Paint(0.19, 0.22, 0.20)
    static let white = Paint(1, 1, 1)
}

enum Backdrop: String, Codable, CaseIterable { case color, gradient, photo, designs }
enum CanvasFormat: String, Codable, CaseIterable {
    case square = "Square", portrait = "Portrait", story = "Story", landscape = "Landscape", wallpaper = "Device wallpaper"
    var ratio: CGFloat {
        switch self { case .square: 1; case .portrait: 4/5; case .story: 9/16; case .landscape: 4/3; case .wallpaper: 9/16 }
    }
}
enum Typeface: String, Codable, CaseIterable {
    case classic = "Classic", modern = "Modern", rounded = "Rounded", mono = "Mono"
    case georgia = "Georgia", palatino = "Palatino", baskerville = "Baskerville", didot = "Didot"
    case avenir = "Avenir Next", futura = "Futura", gillSans = "Gill Sans", helvetica = "Helvetica Neue"
    case typewriter = "American Typewriter", courier = "Courier New"
    case script = "Snell Roundhand", chalkboard = "Chalkboard", marker = "Marker Felt"
    var postScriptName: String? {
        switch self {
        case .georgia: "Georgia"
        case .palatino: "Palatino-Roman"
        case .baskerville: "Baskerville"
        case .didot: "Didot"
        case .avenir: "AvenirNext-Regular"
        case .futura: "Futura-Medium"
        case .gillSans: "GillSans"
        case .helvetica: "HelveticaNeue"
        case .typewriter: "AmericanTypewriter"
        case .courier: "CourierNewPSMT"
        case .script: "SnellRoundhand"
        case .chalkboard: "ChalkboardSE-Regular"
        case .marker: "MarkerFelt-Thin"
        default: nil
        }
    }
    func font(size: CGFloat, bold: Bool = false) -> Font {
        if let name = postScriptName {
            let font = Font.custom(name, fixedSize: size)
            return bold ? font.bold() : font
        }
        let design: Font.Design = self == .classic ? .serif : self == .rounded ? .rounded : self == .mono ? .monospaced : .default
        return .system(size: size, weight: bold ? .bold : .regular, design: design)
    }
}

enum LayerTextAlignment: String, Codable, CaseIterable {
    case left = "Left", center = "Center", right = "Right"
    var textAlignment: TextAlignment {
        switch self { case .left: .leading; case .center: .center; case .right: .trailing }
    }
    var horizontal: HorizontalAlignment {
        switch self { case .left: .leading; case .center: .center; case .right: .trailing }
    }
    var frameAlignment: Alignment {
        switch self { case .left: .leading; case .center: .center; case .right: .trailing }
    }
}
enum TextKind: String, Codable, CaseIterable {
    case plain = "Plain text", quote = "Quote", verse = "Verse"
}
struct TextReference: Codable, Equatable {
    var text = ""
    var scale = 0.45
    var color: Paint?
    var italic = false
    var leadingDash = false
    var spacing = 0.3
}
struct CollageLayer: Identifiable, Codable, Equatable {
    var id = UUID()
    var photo: Data? = nil
    var text = "Your words here"
    var textKind: TextKind?
    var textAlignment: LayerTextAlignment?
    var textOpacity: Double?
    var lineSpacing: Double?
    var textBoxHeight: Double?
    var fitText: Bool?
    var groupID: UUID?
    var reference: TextReference?
    var x: Double = 0.5
    var y: Double = 0.5
    var width: Double = 0.48
    var angle: Double = 0
    var border: Double = 10
    var borderColor = Paint.white
    var borderStyle: PhotoBorderStyle?
    var corner: Double = 8
    var fontSize: Double = 64
    var textColor = Paint.ink
    var typeface = Typeface.classic
    var bold = false
    var crop: PhotoCrop?
    var photoAccent: PhotoAccent?
    var accentColor: Paint?
    var captionPaper: Paint?
    var templateSlot: Bool?
    var photoPlaceholder: Bool?
    var emptyFrameColor: Paint?
    var object: CollageObject?
    var objectOpacity: Double?
    var objectStretch: Double?
    var objectOutline: Bool?
    /// Name of the photo file inside the project folder; only set in stored project JSON.
    var photoFile: String?
    var displayName: String { object?.rawValue ?? (isPhoto ? (photo == nil ? "Empty frame" : "Photo") : text) }
    var isPhoto: Bool { photo != nil || photoFile != nil || templateSlot == true || photoPlaceholder == true }
    var isText: Bool { !isPhoto && object == nil }
    mutating func resize(by factor: Double) {
        guard factor.isFinite, factor > 0 else { return }
        width = min(1.5, max(0.12, width * factor))
        // Text boxes reflow at the chosen font size when their width changes.
    }
    mutating func constrain() {
        x = min(1, max(0, x)); y = min(1, max(0, y))
        width = min(1.5, max(0.12, width))
    }
}
struct Collage: Codable, Equatable {
    var format = CanvasFormat.portrait
    var backdrop = Backdrop.gradient
    var primary = Paint.cream
    var secondary = Paint.peach
    var backgroundPhoto: Data?
    var backgroundPhotoFile: String?
    var backgroundCrop: PhotoCrop?
    var wallpaperDesign: String?
    var layers: [CollageLayer] = []
    var wallpaper: WallpaperSize?
    var templateID: String?
    var paperTexture: PaperTexture?
    var homeScreenGuide: HomeScreenGuide?
    var hasDesign: Bool {
        if !layers.isEmpty || templateID != nil || backgroundPhoto != nil || wallpaperDesign != nil { return true }
        switch backdrop {
        case .color: return primary != .white || (paperTexture ?? .plain) != .plain
        case .gradient: return primary != .cream || secondary != .peach
        default: return true
        }
    }
    func layoutSummary(replacing original: Collage, frames: Int) -> String {
        var details: [String] = []
        if original.photoCount > 0 {
            details.append("Keeps \(counted(original.photoCount, "photo")).")
            let extra = original.photoCount - frames
            if extra > 0 { details.append("\(counted(extra, "extra photo")) outside the new frames.") }
        }
        var replaced = ["the layout"]
        let text = original.layers.filter(\.isText).count
        let stickers = original.layers.filter { $0.object != nil }.count
        if text > 0 { replaced.append(counted(text, "caption")) }
        if stickers > 0 { replaced.append(counted(stickers, "sticker")) }
        if backdrop != original.backdrop || primary != original.primary || secondary != original.secondary ||
            wallpaperDesign != original.wallpaperDesign || backgroundPhoto != original.backgroundPhoto ||
            paperTexture != original.paperTexture || backgroundCrop != original.backgroundCrop {
            replaced.append("the background")
        }
        details.append("Replaces \(replaced.formatted(.list(type: .and))).")
        return details.joined(separator: " ")
    }
    var canvasRatio: CGFloat { format == .wallpaper ? (wallpaper ?? WallpaperSize()).ratio : format.ratio }
    var exportSize: CGSize {
        if format == .wallpaper { return (wallpaper ?? WallpaperSize()).size }
        return CGSize(width: 1800, height: (1800 / canvasRatio).rounded())
    }
    var photoCount: Int { layers.filter { $0.photo != nil }.count }
    var emptySlots: Int { layers.filter { $0.isPhoto && $0.photo == nil }.count }
    mutating func applyHomeGuide(_ guide: HomeScreenGuide) {
        changeCanvas(to: .wallpaper, wallpaper: guide.size)
        convertToFreeform()
        homeScreenGuide = guide
    }
    /// Changes the canvas shape while keeping every frame in the same relative place and size.
    mutating func changeCanvas(to newFormat: CanvasFormat, wallpaper size: WallpaperSize? = nil) {
        let oldRatio = canvasRatio
        format = newFormat
        if newFormat == .wallpaper { wallpaper = size ?? wallpaper ?? WallpaperSize() }
        let ratioChange = canvasRatio / oldRatio
        guard ratioChange.isFinite, abs(ratioChange - 1) > 0.0001 else { return }
        for index in layers.indices where layers[index].isPhoto {
            if let ratio = layers[index].crop?.fixedRatio { layers[index].crop?.fixedRatio = ratio * ratioChange }
        }
    }
    /// A copy without empty photo frames, used to export a collage that still has unfilled slots.
    var withoutEmptyFrames: Collage {
        var copy = self
        copy.layers.removeAll { $0.isPhoto && $0.photo == nil }
        return copy
    }
    mutating func convertToFreeform() {
        for index in layers.indices {
            if layers[index].isPhoto { layers[index].photoPlaceholder = true }
            layers[index].templateSlot = nil
        }
        templateID = nil
    }
    mutating func resizeWallpaper(to size: WallpaperSize) {
        let oldRatio = canvasRatio
        wallpaper = size
        let newRatio = canvasRatio
        if format == .wallpaper && templateID != nil {
            for index in layers.indices where layers[index].isPhoto {
                if let ratio = layers[index].crop?.fixedRatio {
                    layers[index].crop?.fixedRatio = ratio * newRatio / oldRatio
                }
            }
        }
    }
    mutating func addPhoto(_ data: Data) -> UUID? {
        if let index = layers.firstIndex(where: { $0.isPhoto && $0.photo == nil }) {
            layers[index].photo = data
            return layers[index].id
        }
        var layer = CollageLayer(photo: data)
        let offset = Double(photoCount % 9) * 0.025
        layer.x += offset; layer.y += offset
        layers.append(layer)
        return layer.id
    }
}

extension UIImage {
    func importData() -> Data? { pngData() }
}

/// Preserve original bytes and transparency; only display copies are downsampled.
enum ImagePipeline {
    static func validate(_ data: Data) throws -> Data {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              CGImageSourceGetCount(source) > 0,
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int,
              let height = properties[kCGImagePropertyPixelHeight] as? Int, width > 0, height > 0 else {
            throw CocoaError(.fileReadCorruptFile)
        }
        return data
    }
    static func load(_ data: Data) async throws -> Data {
        try await Task.detached(priority: .userInitiated) { try validate(data) }.value
    }
    static func thumbnail(_ data: Data, pixels: Int) -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary),
              let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: max(1, pixels),
                kCGImageSourceShouldCacheImmediately: true
              ] as CFDictionary) else { return nil }
        return UIImage(cgImage: cg)
    }
}

struct WallpaperSize: Codable, Equatable {
    var width: Int = 1080
    var height: Int = 1920
    static let range = 320...6000
    var size: CGSize { CGSize(width: min(6000, max(320, width)), height: min(6000, max(320, height))) }
    /// The dimensions actually used for the canvas and export.
    var clamped: WallpaperSize { WallpaperSize(width: Int(size.width), height: Int(size.height)) }
    var ratio: CGFloat { size.width / size.height }
    @MainActor static var thisDevice: WallpaperSize {
        let pixels = UIScreen.main.nativeBounds.size
        #if targetEnvironment(macCatalyst)
        return WallpaperSize(width: Int(pixels.width), height: Int(pixels.height)).clamped
        #else
        return WallpaperSize(width: Int(min(pixels.width, pixels.height)), height: Int(max(pixels.width, pixels.height)))
        #endif
    }
}
enum CropShape: String, Codable, CaseIterable {
    case original = "Original", square = "Square", portrait = "4:5", landscape = "4:3", wide = "16:9"
    func ratio(for image: CGSize) -> CGFloat {
        switch self {
        case .original: return image.width / max(1, image.height)
        case .square: return 1
        case .portrait: return 4 / 5
        case .landscape: return 4 / 3
        case .wide: return 16 / 9
        }
    }
}
struct PhotoCrop: Codable, Equatable {
    var shape = CropShape.original
    var fixedRatio: Double?
    var zoom: Double = 1
    var x: Double = 0
    var y: Double = 0
    func geometry(image: CGSize, width: CGFloat) -> (frame: CGSize, image: CGSize, offset: CGSize) {
        let frame = CGSize(width: width, height: width / (fixedRatio ?? shape.ratio(for: image)))
        let scale = max(frame.width / max(1, image.width), frame.height / max(1, image.height)) * min(5, max(1, zoom))
        let fitted = CGSize(width: image.width * scale, height: image.height * scale)
        let offset = CGSize(width: max(0, (fitted.width - frame.width) / 2) * min(1, max(-1, x)),
                            height: max(0, (fitted.height - frame.height) / 2) * min(1, max(-1, y)))
        return (frame, fitted, offset)
    }
}

enum PhotoBorderStyle: String, Codable, CaseIterable {
    case none = "None", solid = "Solid", dashed = "Dashed", dotted = "Dotted", double = "Double", instant = "Instant"
    case oak = "Natural Oak", walnut = "Walnut", gold = "Antique Gold", silver = "Brushed Silver", galleryBlack = "Gallery Black", galleryWhite = "Gallery White"
    case woven = "Woven", braided = "Braided"
    case tornPaper = "Torn Paper"
    case scalloped = "Scalloped Lace", looped = "Ribbon Loops", beadedOval = "Beaded Oval", ornate = "Ornate Scroll", artDeco = "Art Deco", postage = "Postage"
    var isDecorative: Bool { [.scalloped, .looped, .beadedOval, .ornate, .artDeco, .postage, .woven, .braided].contains(self) }
    static var decorativeFrames: [Self] { allCases.filter(\.isDecorative) }
    var isPictureFrame: Bool { [.oak, .walnut, .gold, .silver, .galleryBlack, .galleryWhite].contains(self) }
    static var pictureFrames: [Self] { allCases.filter(\.isPictureFrame) }
}

enum PhotoAccent: String, Codable, CaseIterable {
    case tape, pin, clip, stripedTape, photoCorners, binderClip, bow, heartSeal, waxSeal
    var title: String {
        switch self {
        case .stripedTape: "Striped tape"
        case .photoCorners: "Photo corners"
        case .binderClip: "Binder clip"
        case .heartSeal: "Heart seal"
        case .waxSeal: "Wax seal"
        default: rawValue.capitalized
        }
    }
}
enum PaperTexture: String, Codable, CaseIterable { case plain = "Plain", linen = "Linen", ruled = "Notebook", kraft = "Kraft" }

struct SavedTemplate: Identifiable, Codable {
    var id: String
    var name: String
    var layout: Collage
    init(name: String, collage: Collage) {
        id = "custom-" + UUID().uuidString
        self.name = name
        layout = collage
        layout.homeScreenGuide = nil
        // Templates keep colors, not photos, so they stay small.
        layout.backgroundPhoto = nil
        if layout.backdrop == .photo { layout.backdrop = .color }
        layout.templateID = id
        for index in layout.layers.indices where layout.layers[index].isPhoto {
            let layer = layout.layers[index]
            let imageSize = layer.photo.flatMap { ImagePipeline.dimensions($0) } ?? CGSize(width: 1, height: 1)
            var crop = PhotoCrop()
            crop.fixedRatio = layer.crop?.fixedRatio ?? (layer.crop ?? PhotoCrop()).shape.ratio(for: imageSize)
            layout.layers[index].crop = crop
            layout.layers[index].photo = nil
            layout.layers[index].templateSlot = true
        }
    }
    static let fileURL = URL.documentsDirectory.appending(path: "custom-templates.json")
    static func load() throws -> [SavedTemplate] {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return [] }
        return try JSONDecoder().decode([SavedTemplate].self, from: Data(contentsOf: fileURL))
    }
    static func store(_ templates: [SavedTemplate]) throws {
        try JSONEncoder().encode(templates).write(to: fileURL, options: .atomic)
    }
    var template: CollageTemplate {
        CollageTemplate(id: id, name: name, format: layout.format, slots: layout.layers.filter(\.isPhoto).map {
            TemplateSlot(x: $0.x, y: $0.y, width: $0.width, height: $0.width * layout.canvasRatio / ($0.crop?.fixedRatio ?? 1))
        }, background: layout.primary, ink: .ink, collection: .custom, savedLayout: layout)
    }
}

/// Content-addressed names for photo files, so unchanged photos are written to disk once.
enum PhotoFileName {
    nonisolated(unsafe) private static var cache: [Int: [(Data, String)]] = [:]
    nonisolated(unsafe) private static var cachedBytes = 0
    nonisolated(unsafe) private static var cachedEntries = 0
    private static let lock = NSLock()
    static func name(for data: Data) -> String {
        lock.lock(); defer { lock.unlock() }
        if let match = cache[data.count]?.first(where: { $0.0 == data }) { return match.1 }
        let name = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined() + ".img"
        let byteLimit = 16 * 1024 * 1024
        if data.count <= byteLimit {
            if cachedBytes + data.count > byteLimit || cachedEntries >= 200 {
                cache.removeAll(); cachedBytes = 0; cachedEntries = 0
            }
            cache[data.count, default: []].append((data, name))
            cachedBytes += data.count; cachedEntries += 1
        }
        return name
    }
}

/// Decoded images shared by every canvas, so photos are not re-decoded on each redraw.
enum DecodedImages {
    private final class Entry { let data: Data; let image: UIImage; init(_ d: Data, _ i: UIImage) { data = d; image = i } }
    private static let cache: NSCache<NSString, Entry> = { let c = NSCache<NSString, Entry>(); c.countLimit = 60; c.totalCostLimit = 100_000_000; return c }()
    static func image(_ data: Data?, key: String, pixels: Int = 1200) -> UIImage? {
        guard let data, !data.isEmpty else { return nil }
        let cacheKey = "\(key)-\(data.count)-\(pixels)" as NSString
        if let entry = cache.object(forKey: cacheKey), entry.data == data { return entry.image }
        guard let image = ImagePipeline.thumbnail(data, pixels: pixels) else { return nil }
        cache.setObject(Entry(data, image), forKey: cacheKey, cost: Int(image.size.width * image.size.height * 4))
        return image
    }
    static func cached(_ data: Data?, key: String, pixels: Int) -> UIImage? {
        guard let data, let entry = cache.object(forKey: "\(key)-\(data.count)-\(pixels)" as NSString), entry.data == data else { return nil }
        return entry.image
    }
    static func prepare(_ collage: Collage, pixels: Int = 1200) async {
        await Task.detached(priority: .userInitiated) {
            for layer in collage.layers where layer.photo != nil { _ = image(layer.photo, key: layer.id.uuidString, pixels: pixels) }
            _ = image(collage.backgroundPhoto, key: "background", pixels: pixels)
            _ = image(collage.homeScreenGuide?.screenshot, key: "guide", pixels: pixels)
        }.value
    }
}

private struct ExportRenderingKey: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues {
    var exportRendering: Bool { get { self[ExportRenderingKey.self] } set { self[ExportRenderingKey.self] = newValue } }
}
struct PhotoSurface<Content: View>: View {
    let data: Data?
    let key: String
    var pixels = 1200
    var asynchronous = false
    @ViewBuilder let content: (UIImage) -> Content
    @Environment(\.exportRendering) private var exporting
    @State private var loaded: UIImage?
    private struct Request: Hashable {
        let data: Data?; let key: String; let pixels: Int
        func hash(into hasher: inout Hasher) { hasher.combine(key); hasher.combine(data?.count); hasher.combine(pixels) }
    }
    var body: some View {
        let image = (exporting || !asynchronous) ? DecodedImages.image(data, key: key, pixels: pixels) : DecodedImages.cached(data, key: key, pixels: pixels) ?? loaded
        content(image ?? SlotPlaceholder.image)
            .task(id: Request(data: data, key: key, pixels: pixels)) {
                loaded = nil
                guard let data else { return }
                let image = await Task.detached(priority: .userInitiated) { DecodedImages.image(data, key: key, pixels: pixels) }.value
                if !Task.isCancelled { loaded = image }
            }
    }
}

extension CollageLayer {
    mutating func mergeChanges(from original: Self, to edited: Self) {
        if original.photo != edited.photo { photo = edited.photo }
        if original.text != edited.text { text = edited.text }
        if original.textKind != edited.textKind { textKind = edited.textKind }
        if original.textAlignment != edited.textAlignment { textAlignment = edited.textAlignment }
        if original.textOpacity != edited.textOpacity { textOpacity = edited.textOpacity }
        if original.lineSpacing != edited.lineSpacing { lineSpacing = edited.lineSpacing }
        if original.textBoxHeight != edited.textBoxHeight { textBoxHeight = edited.textBoxHeight }
        if original.fitText != edited.fitText { fitText = edited.fitText }
        if original.groupID != edited.groupID { groupID = edited.groupID }
        if original.reference != edited.reference { reference = edited.reference }
        if original.x != edited.x { x = edited.x }
        if original.y != edited.y { y = edited.y }
        if original.width != edited.width { width = edited.width }
        if original.angle != edited.angle { angle = edited.angle }
        if original.border != edited.border { border = edited.border }
        if original.borderColor != edited.borderColor { borderColor = edited.borderColor }
        if original.borderStyle != edited.borderStyle { borderStyle = edited.borderStyle }
        if original.corner != edited.corner { corner = edited.corner }
        if original.fontSize != edited.fontSize { fontSize = edited.fontSize }
        if original.textColor != edited.textColor { textColor = edited.textColor }
        if original.typeface != edited.typeface { typeface = edited.typeface }
        if original.bold != edited.bold { bold = edited.bold }
        if original.crop != edited.crop { crop = edited.crop }
        if original.photoAccent != edited.photoAccent { photoAccent = edited.photoAccent }
        if original.accentColor != edited.accentColor { accentColor = edited.accentColor }
        if original.captionPaper != edited.captionPaper { captionPaper = edited.captionPaper }
        if original.object != edited.object { object = edited.object }
        if original.objectOpacity != edited.objectOpacity { objectOpacity = edited.objectOpacity }
        if original.objectStretch != edited.objectStretch { objectStretch = edited.objectStretch }
        if original.objectOutline != edited.objectOutline { objectOutline = edited.objectOutline }
    }
}

extension Typeface {
    func uiFont(size: Double, bold: Bool = false, italic: Bool = false) -> UIFont {
        var font = postScriptName.flatMap { UIFont(name: $0, size: size) } ?? UIFont.systemFont(ofSize: size)
        if postScriptName == nil {
            let design: UIFontDescriptor.SystemDesign = self == .classic ? .serif : self == .rounded ? .rounded : self == .mono ? .monospaced : .default
            if let descriptor = font.fontDescriptor.withDesign(design) { font = UIFont(descriptor: descriptor, size: size) }
        }
        var traits = font.fontDescriptor.symbolicTraits
        if bold { traits.insert(.traitBold) }; if italic { traits.insert(.traitItalic) }
        if let descriptor = font.fontDescriptor.withSymbolicTraits(traits) { font = UIFont(descriptor: descriptor, size: size) }
        return font
    }
}
extension CollageLayer {
    func measuredTextHeight(font: Double) -> Double {
        let padding: Double = captionPaper == nil ? 0 : 32
        let available = max(1, width * 1000 - padding)
        let paragraph = NSMutableParagraphStyle(); paragraph.lineSpacing = lineSpacing ?? 0
        func measure(_ text: String, size: Double, bold: Bool = false, italic: Bool = false) -> Double {
            ceil(((text.isEmpty ? " " : text) as NSString).boundingRect(with: CGSize(width: available, height: .greatestFiniteMagnitude), options: [.usesLineFragmentOrigin, .usesFontLeading], attributes: [.font: typeface.uiFont(size: size, bold: bold, italic: italic), .paragraphStyle: paragraph], context: nil).height)
        }
        var height = measure(text, size: font, bold: bold)
        if textKind != nil && textKind != .plain, let reference, !reference.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            height += font * reference.spacing + measure((reference.leadingDash ? "— " : "") + reference.text, size: font * reference.scale, italic: reference.italic)
        }
        return height + padding
    }
    func fittedFontSize(canvasRatio: Double) -> Double {
        guard fitText == true else { return fontSize }
        let height = (textBoxHeight ?? 0.3) * 1000 / canvasRatio
        var low = 1.0, high = fontSize
        for _ in 0..<14 { let mid = (low + high) / 2; if measuredTextHeight(font: mid) <= height { low = mid } else { high = mid } }
        return low
    }
    func textHeight(canvasRatio: Double) -> Double {
        fitText == true ? (textBoxHeight ?? 0.3) * 1000 / canvasRatio : measuredTextHeight(font: fontSize)
    }
    func textOverflows(canvasRatio: Double) -> Bool {
        guard isText else { return false }
        if fitText == true && measuredTextHeight(font: fittedFontSize(canvasRatio: canvasRatio)) > textHeight(canvasRatio: canvasRatio) + 1 { return true }
        let half = textHeight(canvasRatio: canvasRatio) * canvasRatio / 2000
        return y - half < 0 || y + half > 1 || x - width / 2 < 0 || x + width / 2 > 1
    }
    func normalizedSize(canvasRatio: Double) -> CGSize {
        if isText { return CGSize(width: width, height: textHeight(canvasRatio: canvasRatio) * canvasRatio / 1000) }
        if object != nil { return CGSize(width: width, height: width * (objectStretch ?? 1) * canvasRatio) }
        let size = photo.flatMap { ImagePipeline.dimensions($0) } ?? CGSize(width: 1, height: 1)
        let aspect = crop?.fixedRatio ?? (crop ?? PhotoCrop()).shape.ratio(for: size)
        return CGSize(width: width, height: width / aspect * canvasRatio)
    }
}
extension ImagePipeline {
    static func dimensions(_ data: Data) -> CGSize? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let info = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let w = info[kCGImagePropertyPixelWidth] as? Double, let h = info[kCGImagePropertyPixelHeight] as? Double else { return nil }
        let orientation = info[kCGImagePropertyOrientation] as? Int ?? 1
        return orientation >= 5 ? CGSize(width: h, height: w) : CGSize(width: w, height: h)
    }
}
extension Collage {
    mutating func transformLayer(id: UUID, to value: CollageLayer, selection: Set<UUID> = []) {
        guard let index = layers.firstIndex(where: { $0.id == id }) else { return }
        let original = layers[index]
        let targets = Set(layers.filter { $0.id == id || (original.groupID != nil && $0.groupID == original.groupID) || (selection.contains(id) && selection.contains($0.id)) }.map(\.id))
        let factor = value.width / max(0.001, original.width)
        let angle = (value.angle - original.angle) * .pi / 180
        for i in layers.indices where targets.contains(layers[i].id) && i != index {
            let dx = layers[i].x - original.x, dy = (layers[i].y - original.y) / canvasRatio
            layers[i].x = value.x + factor * (dx * cos(angle) - dy * sin(angle))
            layers[i].y = value.y + factor * (dx * sin(angle) + dy * cos(angle)) * canvasRatio
            layers[i].width *= factor; layers[i].angle += value.angle - original.angle
        }
        layers[index] = value
    }
    mutating func align(_ ids: Set<UUID>, action: String) {
        let indices = layers.indices.filter { ids.contains(layers[$0].id) }
        guard indices.count > 1 else { return }
        let horizontal = ["Left", "Center", "Right", "Space horizontally"].contains(action)
        func center(_ i: Int) -> Double { horizontal ? layers[i].x : layers[i].y }
        func extent(_ i: Int) -> Double { let s = layers[i].normalizedSize(canvasRatio: canvasRatio); return horizontal ? s.width : s.height }
        let low = indices.map { center($0) - extent($0) / 2 }.min() ?? 0
        let high = indices.map { center($0) + extent($0) / 2 }.max() ?? 1
        if action.hasPrefix("Space") {
            guard indices.count > 2 else { return }
            let sorted = indices.sorted { center($0) < center($1) }
            let gap = (high - low - sorted.reduce(0) { $0 + extent($1) }) / Double(sorted.count - 1)
            var cursor = low
            for i in sorted {
                let size = extent(i), position = cursor + size / 2
                if horizontal { layers[i].x = position } else { layers[i].y = position }
                cursor += size + gap
            }
        } else {
            for i in indices {
                let position = ["Left", "Top"].contains(action) ? low + extent(i) / 2 : ["Right", "Bottom"].contains(action) ? high - extent(i) / 2 : (low + high) / 2
                if horizontal { layers[i].x = position } else { layers[i].y = position }
            }
        }
    }
}

extension CollageLayer {
    func renderPixels(canvasWidth: Double) -> Int {
        guard let photo, let size = ImagePipeline.dimensions(photo) else { return 1200 }
        let geometry = (crop ?? PhotoCrop()).geometry(image: size, width: canvasWidth * width)
        return min(6000, max(1, Int(ceil(max(geometry.image.width, geometry.image.height)))))
    }
}
extension Collage {
    var backgroundRenderPixels: Int {
        guard let backgroundPhoto, let size = ImagePipeline.dimensions(backgroundPhoto) else { return 1200 }
        var crop = backgroundCrop ?? PhotoCrop(); crop.fixedRatio = canvasRatio
        let image = crop.geometry(image: size, width: exportSize.width).image
        return min(6000, max(1, Int(ceil(max(image.width, image.height)))))
    }
}
extension DecodedImages {
    static func prepareExport(_ collage: Collage) async {
        await Task.detached(priority: .userInitiated) {
            for layer in collage.layers where layer.photo != nil {
                _ = image(layer.photo, key: layer.id.uuidString, pixels: layer.renderPixels(canvasWidth: collage.exportSize.width))
            }
            _ = image(collage.backgroundPhoto, key: "background", pixels: collage.backgroundRenderPixels)
        }.value
    }
}

extension Collage {
    func validateImportedLayout() throws {
        guard canvasRatio.isFinite, canvasRatio > 0 else { throw CocoaError(.fileReadCorruptFile) }
        for layer in layers {
            let numbers = [layer.x, layer.y, layer.width, layer.angle, layer.fontSize, layer.border, layer.corner, layer.lineSpacing ?? 0, layer.textBoxHeight ?? 0.3, layer.objectStretch ?? 1]
            guard numbers.allSatisfy({ $0.isFinite && abs($0) < 100_000 }),
                  layer.width > 0, layer.fontSize > 0, layer.border >= 0, layer.corner >= 0,
                  (layer.objectStretch ?? 1) > 0, (layer.textBoxHeight ?? 0.3) > 0,
                  (layer.crop?.fixedRatio ?? 1) > 0 else { throw CocoaError(.fileReadCorruptFile) }
        }
    }
}


extension Collage {
    /// Applying a layout never discards surplus photos or changes the user's canvas destination.
    mutating func applyLayout(_ template: CollageTemplate, wallpaper size: WallpaperSize) {
        let photoLayers = layers.filter { $0.photo != nil }
        let originalFormat = format
        let originalWallpaper = wallpaper
        let guide = homeScreenGuide
        var replacement = template.makeCollage(photos: photoLayers.compactMap(\.photo), wallpaper: size)
        replacement.changeCanvas(to: originalFormat, wallpaper: originalWallpaper ?? size)
        let filled = replacement.layers.filter { $0.photo != nil }.count
        replacement.layers.append(contentsOf: photoLayers.dropFirst(filled).map { layer in
            var copy = layer; copy.groupID = nil; return copy
        })
        replacement.homeScreenGuide = guide
        self = replacement
    }
}
