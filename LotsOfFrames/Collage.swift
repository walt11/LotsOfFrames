import SwiftUI
import UIKit
import CryptoKit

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

enum Backdrop: String, Codable, CaseIterable { case color, gradient, photo }
enum CanvasFormat: String, Codable, CaseIterable {
    case square = "Square", portrait = "Portrait", story = "Story", landscape = "Landscape", wallpaper = "Device wallpaper"
    var ratio: CGFloat {
        switch self { case .square: 1; case .portrait: 4/5; case .story: 9/16; case .landscape: 4/3; case .wallpaper: 9/16 }
    }
}
enum Typeface: String, Codable, CaseIterable {
    case classic = "Classic", modern = "Modern", rounded = "Rounded", mono = "Mono"
    var design: Font.Design {
        switch self { case .classic: .serif; case .modern: .default; case .rounded: .rounded; case .mono: .monospaced }
    }
}
struct CollageLayer: Identifiable, Codable, Equatable {
    var id = UUID()
    var photo: Data? = nil
    var text = "Your words here"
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
    var object: CollageObject?
    var objectOpacity: Double?
    var objectStretch: Double?
    var objectOutline: Bool?
    /// Name of the photo file inside the project folder; only set in stored project JSON.
    var photoFile: String?
    var displayName: String { object?.rawValue ?? (isPhoto ? (photo == nil ? "Empty frame" : "Photo") : text) }
    var isPhoto: Bool { photo != nil || photoFile != nil || templateSlot == true || photoPlaceholder == true }
    mutating func resize(by factor: Double) {
        guard factor.isFinite, factor > 0 else { return }
        let previous = width
        width = min(1.5, max(0.12, width * factor))
        if !isPhoto && object == nil { fontSize = min(200, max(16, fontSize * width / previous)) }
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
    var layers: [CollageLayer] = []
    var wallpaper: WallpaperSize?
    var templateID: String?
    var paperTexture: PaperTexture?
    var homeScreenGuide: HomeScreenGuide?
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

@MainActor
final class Studio: ObservableObject {
    /// A history snapshot. Ordinary edits restore only objects; canvas-wide changes
    /// (templates, blank slate, canvas size) restore the whole collage.
    struct HistoryEntry {
        var collage: Collage
        var restoresCanvas: Bool
    }
    @Published var collage = Collage() {
        didSet {
            guard historyReady, !restoring, (oldValue.layers != collage.layers || oldValue.templateID != collage.templateID) else { return }
            record(oldValue, restoresCanvas: false)
        }
    }
    @Published private(set) var undoHistory: [HistoryEntry] = []
    @Published private(set) var redoHistory: [HistoryEntry] = []
    private var historyReady = false
    private var restoring = false
    private var lastEdit = Date.distantPast
    private func record(_ snapshot: Collage, restoresCanvas: Bool) {
        let now = Date()
        if now.timeIntervalSince(lastEdit) > 0.5 {
            undoHistory.append(HistoryEntry(collage: snapshot, restoresCanvas: restoresCanvas))
            if undoHistory.count > 30 { undoHistory.removeFirst() }
        } else if restoresCanvas, let last = undoHistory.indices.last {
            undoHistory[last].restoresCanvas = true
        }
        lastEdit = now
        redoHistory.removeAll()
    }
    /// Applies a canvas-wide change as one undoable step that also restores background and size.
    /// Starts a new undo step, so separate gestures never merge even when they follow quickly.
    func beginEdit() { lastEdit = .distantPast }
    func replaceCanvas(coalescing: Bool = false, _ update: (inout Collage) -> Void) {
        let previous = collage
        if !coalescing { lastEdit = .distantPast }
        restoring = true; update(&collage); restoring = false
        guard previous != collage else { return }
        record(previous, restoresCanvas: true)
        if !coalescing { lastEdit = .distantPast }
        if !collage.layers.contains(where: { $0.id == selected }) { selected = nil }
    }
    func undo() {
        guard let entry = undoHistory.popLast() else { return }
        redoHistory.append(HistoryEntry(collage: collage, restoresCanvas: entry.restoresCanvas))
        restore(entry)
    }
    func redo() {
        guard let entry = redoHistory.popLast() else { return }
        undoHistory.append(HistoryEntry(collage: collage, restoresCanvas: entry.restoresCanvas))
        restore(entry)
    }
    private func restore(_ entry: HistoryEntry) {
        restoring = true
        if entry.restoresCanvas {
            var restored = entry.collage
            if let current = collage.homeScreenGuide, let previous = restored.homeScreenGuide,
               current.screenshot == previous.screenshot, current.screenshotFile == previous.screenshotFile {
                restored.homeScreenGuide?.visible = current.visible
                restored.homeScreenGuide?.opacity = current.opacity
            }
            collage = restored
        }
        else {
            // Keep canvas settings and editing guides at their current values.
            var updated = collage
            updated.layers = entry.collage.layers
            updated.templateID = entry.collage.templateID
            collage = updated
        }
        restoring = false
        lastEdit = .distantPast
        if !collage.layers.contains(where: { $0.id == selected }) { selected = nil }
        scheduleSave()
    }
    @Published var customTemplates: [SavedTemplate] = []
    @Published var selected: UUID?
    @Published var message: String?
    private var pendingSave: Task<Void, Never>?
    private var project: CollageProject?
    init(project: CollageProject? = nil) {
        self.project = project
        defer { historyReady = true }
        if ProcessInfo.processInfo.arguments.contains("--uitesting") {
            if ProcessInfo.processInfo.arguments.contains("--home-guide-fixture") {
                let format = UIGraphicsImageRendererFormat(); format.scale = 1
                let image = UIGraphicsImageRenderer(size:CGSize(width:600,height:1200),format:format).image { context in
                    UIColor.systemIndigo.setFill(); context.fill(CGRect(x:0,y:0,width:600,height:1200))
                    UIColor.white.setFill(); UIBezierPath(roundedRect:CGRect(x:60,y:160,width:250,height:240),cornerRadius:24).fill()
                    UIColor.systemOrange.setFill(); UIBezierPath(roundedRect:CGRect(x:70,y:520,width:90,height:90),cornerRadius:18).fill()
                }
                let guide = HomeScreenGuide(screenshot:image.pngData() ?? Data(),size:WallpaperSize(width:600,height:1200))
                collage.applyHomeGuide(guide)
            }
            if ProcessInfo.processInfo.arguments.contains("--photo-fixture") {
                let image = UIGraphicsImageRenderer(size: CGSize(width: 600, height: 400)).image { context in
                    UIColor.systemTeal.setFill(); context.fill(CGRect(x: 0, y: 0, width: 600, height: 400))
                    UIColor.systemOrange.setFill(); context.fill(CGRect(x: 300, y: 0, width: 300, height: 400))
                }
                if let data = image.pngData() { selected = collage.addPhoto(data) }
            }
            return
        }
        do { customTemplates = try SavedTemplate.load() }
        catch { message = "Your custom templates could not be opened. \(error.localizedDescription)" }
        if let project {
            collage = project.collage
            collage.convertToFreeform()
        }
    }
    func saveTemplate(name: String) {
        let title = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty, collage.layers.contains(where: \.isPhoto) else { return }
        let template = SavedTemplate(name: title, collage: collage)
        persistTemplates(customTemplates + [template])
    }
    func deleteTemplate(id: String) { persistTemplates(customTemplates.filter { $0.id != id }) }
    private func persistTemplates(_ templates: [SavedTemplate]) {
        do {
            if !ProcessInfo.processInfo.arguments.contains("--uitesting") {
                try SavedTemplate.store(templates)
            }
            customTemplates = templates
        } catch { message = "Could not save custom templates. \(error.localizedDescription)" }
    }
    func scheduleSave() {
        guard !ProcessInfo.processInfo.arguments.contains("--uitesting") else { return }
        pendingSave?.cancel()
        pendingSave = Task { [weak self] in
            do { try await Task.sleep(for: .milliseconds(450)) } catch { return }
            self?.save()
        }
    }
    /// Saves the project. A final save (leaving the editor or the app) also refreshes the Projects thumbnail.
    @discardableResult func save(final: Bool = false) -> Bool {
        guard !ProcessInfo.processInfo.arguments.contains("--uitesting"), var project else { return true }
        pendingSave?.cancel()
        do {
            if project.collage != collage {
                project.collage = collage; project.modified = Date()
                try project.save()
                self.project = project
                thumbnailStale = true
            }
            if final && thumbnailStale {
                try project.saveThumbnail()
                thumbnailStale = false
            }
        }
        catch { message = "Could not save this project. \(error.localizedDescription)"; return false }
        return true
    }
    private var thumbnailStale = false
    func moveSelected(toFront: Bool) {
        lastEdit = .distantPast
        guard let index = collage.layers.firstIndex(where: { $0.id == selected }) else { return }
        let item = collage.layers.remove(at: index)
        collage.layers.insert(item, at: toFront ? collage.layers.count : 0)
    }
    func resetCanvas() {
        replaceCanvas { collage in
            var blank = Collage()
            blank.format = collage.format
            blank.wallpaper = collage.wallpaper
            blank.backdrop = .color
            blank.primary = .white
            collage = blank
        }
        selected = nil
    }
    func deleteSelected() {
        lastEdit = .distantPast
        collage.layers.removeAll { $0.id == selected }; selected = nil
    }
}

extension UIImage {
    func importData() -> Data? {
        let factor = min(1, 2400 / max(size.width, size.height))
        let format = UIGraphicsImageRendererFormat(); format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: size.width * factor, height: size.height * factor), format: format)
            .image { _ in draw(in: CGRect(origin: .zero, size: CGSize(width: size.width * factor, height: size.height * factor))) }
            .jpegData(compressionQuality: 0.9)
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
        return WallpaperSize(width: Int(min(pixels.width, pixels.height)), height: Int(max(pixels.width, pixels.height)))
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
            let imageSize = layer.photo.flatMap { UIImage(data: $0)?.size } ?? CGSize(width: 1, height: 1)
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
    private static let cache: NSCache<NSString, Entry> = { let c = NSCache<NSString, Entry>(); c.countLimit = 80; c.totalCostLimit = 320_000_000; return c }()
    static func image(_ data: Data?, key: String) -> UIImage? {
        guard let data, !data.isEmpty else { return nil }
        let cacheKey = "\(key)-\(data.count)" as NSString
        if let entry = cache.object(forKey: cacheKey), entry.data == data { return entry.image }
        guard let image = UIImage(data: data) else { return nil }
        let prepared = image.preparingForDisplay() ?? image
        cache.setObject(Entry(data, prepared), forKey: cacheKey, cost: Int(prepared.size.width * prepared.size.height * prepared.scale * prepared.scale * 4))
        return prepared
    }
}
