import SwiftUI
import UniformTypeIdentifiers

struct CollageProject: Identifiable, Codable {
    var id = UUID()
    var name: String
    var modified = Date()
    var collage: Collage
    static var directory: URL { URL.documentsDirectory.appending(path: "Projects", directoryHint: .isDirectory) }
    var url: URL { Self.directory.appending(path: "\(id.uuidString).json") }
    /// Photos and the thumbnail live beside the JSON so autosaves stay small.
    var assetsDirectory: URL { Self.directory.appending(path: id.uuidString, directoryHint: .isDirectory) }
    var thumbnailURL: URL { assetsDirectory.appending(path: "thumbnail.jpg") }
    func save() throws {
        let fm = FileManager.default
        try fm.createDirectory(at: assetsDirectory, withIntermediateDirectories: true)
        var stored = self
        var used: Set<String> = []
        func store(_ data: Data?, existing: String?) throws -> String? {
            guard let data, !data.isEmpty else {
                if let existing { used.insert(existing) }
                return existing
            }
            let name = PhotoFileName.name(for: data)
            let file = assetsDirectory.appending(path: name)
            if !fm.fileExists(atPath: file.path) { try data.write(to: file, options: .atomic) }
            used.insert(name)
            return name
        }
        for index in stored.collage.layers.indices {
            let layer = stored.collage.layers[index]
            stored.collage.layers[index].photoFile = try store(layer.photo, existing: layer.photoFile)
            stored.collage.layers[index].photo = nil
        }
        stored.collage.backgroundPhotoFile = try store(stored.collage.backgroundPhoto, existing: stored.collage.backgroundPhotoFile)
        stored.collage.backgroundPhoto = nil
        if let guide = stored.collage.homeScreenGuide {
            stored.collage.homeScreenGuide?.screenshotFile = try store(guide.screenshot, existing: guide.screenshotFile)
            stored.collage.homeScreenGuide?.screenshot = Data()
        }
        try JSONEncoder().encode(stored).write(to: url, options: .atomic)
        // Remove photos that are no longer used by this project.
        for file in (try? fm.contentsOfDirectory(at: assetsDirectory, includingPropertiesForKeys: nil)) ?? []
        where file.pathExtension == "img" && !used.contains(file.lastPathComponent) {
            try? fm.removeItem(at: file)
        }
    }
    /// Loads a project. Without photos, only the name, date, and layout are read (for the Projects list).
    static func load(from url: URL, photos: Bool = true) throws -> CollageProject {
        var project = try JSONDecoder().decode(CollageProject.self, from: Data(contentsOf: url))
        guard photos else { return project }
        let folder = project.assetsDirectory
        func read(_ name: String?) throws -> Data? {
            guard let name else { return nil }
            return try Data(contentsOf: folder.appending(path: name))
        }
        for index in project.collage.layers.indices {
            if project.collage.layers[index].photo == nil, let data = try read(project.collage.layers[index].photoFile) {
                project.collage.layers[index].photo = data
            }
            project.collage.layers[index].photoFile = nil
        }
        if project.collage.backgroundPhoto == nil { project.collage.backgroundPhoto = try read(project.collage.backgroundPhotoFile) }
        project.collage.backgroundPhotoFile = nil
        if let guide = project.collage.homeScreenGuide {
            if guide.screenshot.isEmpty, let data = try read(guide.screenshotFile) { project.collage.homeScreenGuide?.screenshot = data }
            project.collage.homeScreenGuide?.screenshotFile = nil
        }
        return project
    }
    func delete() throws {
        let fm = FileManager.default
        // Copy the package before deleting anything, even if some photos are damaged/missing.
        try fm.createDirectory(at: Self.trashDirectory, withIntermediateDirectories: true)
        let staging = Self.trashDirectory.appending(path: UUID().uuidString + ".staging", directoryHint: .isDirectory)
        try fm.createDirectory(at: staging, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: staging) }
        try fm.copyItem(at: url, to: staging.appending(path: "project.json"))
        if fm.fileExists(atPath: assetsDirectory.path) { try fm.copyItem(at: assetsDirectory, to: staging.appending(path: "assets", directoryHint: .isDirectory)) }
        let destination = Self.deletedURL(id)
        if fm.fileExists(atPath: destination.path) { throw CocoaError(.fileWriteFileExists) }
        try fm.moveItem(at: staging, to: destination)
        try fm.removeItem(at: url)
        try? fm.removeItem(at: assetsDirectory)
    }
    @MainActor func saveThumbnail() throws {
        let width: CGFloat = 400 * min(1, collage.canvasRatio)
        let renderer = ImageRenderer(content: CanvasView(collage: .constant(collage), selected: .constant(nil), editing: false)
            .frame(width: width, height: (width / collage.canvasRatio).rounded()))
        renderer.scale = 2
        guard let data = renderer.uiImage?.jpegData(compressionQuality: 0.8) else { return }
        try FileManager.default.createDirectory(at: assetsDirectory, withIntermediateDirectories: true)
        try data.write(to: thumbnailURL, options: .atomic)
    }
}


actor ProjectDisk {
    static let shared = ProjectDisk()
    func save(_ project: CollageProject) throws {
        if let current = try? CollageProject.load(from: project.url, photos: false), current.modified > project.modified { return }
        try project.save()
    }
    func writeThumbnail(_ data: Data, project: CollageProject) throws {
        guard let current = try? CollageProject.load(from: project.url, photos: false), current.modified == project.modified else { return }
        try FileManager.default.createDirectory(at: project.assetsDirectory, withIntermediateDirectories: true)
        try data.write(to: project.thumbnailURL, options: .atomic)
    }
}
extension CollageProject {
    static func deletedURL(_ id: UUID) -> URL { trashDirectory.appending(path: "\(id.uuidString).deleted", directoryHint: .isDirectory) }
    static var trashDirectory: URL { URL.documentsDirectory.appending(path: "Recently Deleted", directoryHint: .isDirectory) }
    @MainActor func thumbnailData() async -> Data? {
        let width = 400 * min(1, collage.canvasRatio)
        let renderer = ImageRenderer(content: CanvasView(collage: .constant(collage), selected: .constant(nil), editing: false)
            .frame(width: width, height: width / collage.canvasRatio))
        renderer.scale = 2
        guard let image = renderer.uiImage else { return nil }
        return await Task.detached { image.jpegData(compressionQuality: 0.8) }.value
    }
    static func listProjects(in directory: URL = Self.directory, legacyURL: URL = URL.documentsDirectory.appending(path: "collage-draft.json")) throws -> ([CollageProject], [String]) {
        let fm = FileManager.default
        try fm.createDirectory(at: directory, withIntermediateDirectories: true)
        var warnings: [String] = []
        let marker = directory.appending(path: ".draft-migrated")
        let legacy = legacyURL
        if !fm.fileExists(atPath: marker.path) {
            do {
                if fm.fileExists(atPath: legacy.path) {
                    var collage = try JSONDecoder().decode(Collage.self, from: Data(contentsOf: legacy))
                    collage.convertToFreeform()
                    try CollageProject(name: "My collage", collage: collage).save()
                }
                try Data().write(to: marker, options: .atomic)
            } catch { warnings.append("The old draft could not be migrated. It has been kept for recovery; your other projects are available.") }
        }
        var projects: [CollageProject] = []
        for url in try fm.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil) where url.pathExtension == "json" {
            do { projects.append(try load(from: url, photos: false)) }
            catch { warnings.append("Could not read project \(url.lastPathComponent). The file has been kept.") }
        }
        return (projects.sorted { $0.modified > $1.modified }, warnings)
    }
    func exportBackup() throws -> URL {
        let full = try Self.load(from: url)
        let backup = URL.temporaryDirectory.appending(path: "LotsOfFrames-backup-\(UUID().uuidString).json")
        try JSONEncoder().encode(full).write(to: backup, options: .atomic)
        return backup
    }
    static func importBackup(_ url: URL) throws {
        var project = try JSONDecoder().decode(Self.self, from: Data(contentsOf: url))
        // Backups must contain their own photos, never paths into another project.
        guard project.collage.backgroundPhotoFile == nil,
              project.collage.homeScreenGuide?.screenshotFile == nil,
              project.collage.layers.allSatisfy({ $0.photoFile == nil }) else { throw CocoaError(.fileReadCorruptFile) }
        for data in project.collage.layers.compactMap(\.photo) + [project.collage.backgroundPhoto, project.collage.homeScreenGuide?.screenshot].compactMap({ $0 }) {
            _ = try ImagePipeline.validate(data)
        }
        try project.collage.validateImportedLayout()
        project.id = UUID(); project.modified = Date()
        try project.save()
    }
    static func restoreDeleted(_ url: URL) throws {
        let packaged = url.pathExtension == "deleted"
        var project = try JSONDecoder().decode(Self.self, from: Data(contentsOf: packaged ? url.appending(path: "project.json") : url))
        if FileManager.default.fileExists(atPath: project.url.path) { project.id = UUID() }
        if packaged {
            let assets = url.appending(path: "assets", directoryHint: .isDirectory)
            if FileManager.default.fileExists(atPath: assets.path) {
                if FileManager.default.fileExists(atPath: project.assetsDirectory.path) { project.id = UUID() }
                try FileManager.default.copyItem(at: assets, to: project.assetsDirectory)
            }
        }
        project.modified = Date(); try project.save()
        try FileManager.default.removeItem(at: url)
    }

}
struct DeletedProjectSummary: Codable, Identifiable { let id: UUID; let name: String; let modified: Date; var archiveURL: URL? }
