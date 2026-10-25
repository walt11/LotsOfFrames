import SwiftUI
import UIKit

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
    var displayName: String { object?.rawValue ?? (isPhoto ? (photo == nil ? "Empty frame" : "Photo") : text) }
    var isLocked: Bool { false }
    var isPhoto: Bool { photo != nil || templateSlot == true || photoPlaceholder == true }
    mutating func resize(by factor: Double) {
        guard !isLocked, factor.isFinite, factor > 0 else { return }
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
        let oldRatio = canvasRatio
        format = .wallpaper
        wallpaper = guide.size
        let ratioChange = canvasRatio / oldRatio
        for index in layers.indices where layers[index].isPhoto {
            if let ratio = layers[index].crop?.fixedRatio { layers[index].crop?.fixedRatio = ratio * ratioChange }
        }
        convertToFreeform()
        homeScreenGuide = guide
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
    @Published var collage = Collage() {
        didSet {
            guard historyReady, !restoring, (oldValue.layers != collage.layers || oldValue.templateID != collage.templateID) else { return }
            let now = Date()
            if now.timeIntervalSince(lastEdit) > 0.5 {
                undoHistory.append(oldValue)
                if undoHistory.count > 30 { undoHistory.removeFirst() }
            }
            lastEdit = now
            redoHistory.removeAll()
        }
    }
    @Published private(set) var undoHistory: [Collage] = []
    @Published private(set) var redoHistory: [Collage] = []
    private var historyReady = false
    private var restoring = false
    private var lastEdit = Date.distantPast
    func undo() {
        guard let previous = undoHistory.popLast() else { return }
        restoring = true; redoHistory.append(collage); restoreObjects(from: previous); restoring = false
        lastEdit = .distantPast
        if !collage.layers.contains(where: { $0.id == selected }) { selected = nil }
        scheduleSave()
    }
    func redo() {
        guard let next = redoHistory.popLast() else { return }
        restoring = true; undoHistory.append(collage); restoreObjects(from: next); restoring = false
        lastEdit = .distantPast
        if !collage.layers.contains(where: { $0.id == selected }) { selected = nil }
        scheduleSave()
    }
    private func restoreObjects(from snapshot: Collage) {
        // Keep canvas settings and editing guides at their current values.
        var updated = collage
        updated.layers = snapshot.layers
        updated.templateID = snapshot.templateID
        collage = updated
    }
    @Published var customTemplates: [SavedTemplate] = []
    private let templatesURL = URL.documentsDirectory.appending(path: "custom-templates.json")
    @Published var selected: UUID?
    @Published var message: String?
    private var pendingSave: Task<Void, Never>?
    private let draftURL: URL
    private var project: CollageProject?
    init(project: CollageProject? = nil) {
        self.project = project
        defer { historyReady = true }
        draftURL = URL.documentsDirectory.appending(path: "collage-draft.json")
        if ProcessInfo.processInfo.arguments.contains("--uitesting") {
            if ProcessInfo.processInfo.arguments.contains("--home-guide-fixture") {
                let format = UIGraphicsImageRendererFormat(); format.scale = 1
                let image = UIGraphicsImageRenderer(size:CGSize(width:600,height:1200),format:format).image { context in
                    UIColor.systemIndigo.setFill(); context.fill(CGRect(x:0,y:0,width:600,height:1200))
                    UIColor.white.setFill(); UIBezierPath(roundedRect:CGRect(x:60,y:160,width:250,height:240),cornerRadius:24).fill()
                    UIColor.systemOrange.setFill(); UIBezierPath(roundedRect:CGRect(x:70,y:520,width:90,height:90),cornerRadius:18).fill()
                }
                let guide = HomeScreenGuide(screenshot:image.pngData() ?? Data(),size:WallpaperSize(width:600,height:1200),
                    areas:[HomeArea(kind:.widget,x:0.1,y:0.133,width:0.417,height:0.2),HomeArea(x:0.117,y:0.433,width:0.15,height:0.1)])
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
        if FileManager.default.fileExists(atPath: templatesURL.path) {
            do { customTemplates = try JSONDecoder().decode([SavedTemplate].self, from: Data(contentsOf: templatesURL)) }
            catch { message = "Your custom templates could not be opened. \(error.localizedDescription)" }
        }
        if let project {
            collage = project.collage
            collage.convertToFreeform()
            return
        }
        if FileManager.default.fileExists(atPath: draftURL.path) {
            do { collage = try JSONDecoder().decode(Collage.self, from: Data(contentsOf: draftURL)) }
            catch { message = "Your saved draft could not be opened. \(error.localizedDescription)" }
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
                try JSONEncoder().encode(templates).write(to: templatesURL, options: .atomic)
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
    func save() {
        guard !ProcessInfo.processInfo.arguments.contains("--uitesting") else { return }
        do {
            if var project {
                project.collage = collage; project.modified = Date()
                try project.save()
                self.project = project
            } else { try JSONEncoder().encode(collage).write(to: draftURL, options: .atomic) }
        }
        catch { message = "Could not save this draft. \(error.localizedDescription)" }
    }
    func moveSelected(toFront: Bool) {
        lastEdit = .distantPast
        guard let index = collage.layers.firstIndex(where: { $0.id == selected }) else { return }
        guard !collage.layers[index].isLocked else { return }
        let item = collage.layers.remove(at: index)
        collage.layers.insert(item, at: toFront ? collage.layers.count : 0)
    }
    func resetCanvas() {
        lastEdit = .distantPast
        var blank = Collage()
        blank.format = collage.format
        blank.wallpaper = collage.wallpaper
        blank.backdrop = .color
        blank.primary = .white
        collage = blank
        selected = nil
    }
    func deleteSelected() {
        lastEdit = .distantPast
        if let index = collage.layers.firstIndex(where: { $0.id == selected }), collage.layers[index].isLocked {
            collage.layers[index].photo = nil
        } else { collage.layers.removeAll { $0.id == selected }; selected = nil }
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
    var size: CGSize { CGSize(width: min(6000, max(320, width)), height: min(6000, max(320, height))) }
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

enum PhotoAccent: String, Codable, CaseIterable { case tape, pin, clip }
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
    var template: CollageTemplate {
        CollageTemplate(id: id, name: name, format: layout.format, slots: layout.layers.filter(\.isPhoto).map {
            TemplateSlot(x: $0.x, y: $0.y, width: $0.width, height: $0.width * layout.canvasRatio / ($0.crop?.fixedRatio ?? 1))
        }, background: layout.primary, ink: .ink, collection: .custom, savedLayout: layout)
    }
}
