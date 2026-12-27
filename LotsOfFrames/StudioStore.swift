import SwiftUI
import UIKit

@MainActor
final class Studio: ObservableObject {
    struct HistoryEntry {
        var collage: Collage
        var after: Collage
        var restoresCanvas: Bool
    }
    @Published var collage = Collage() {
        didSet {
            guard historyReady, !restoring, oldValue.layers != collage.layers || oldValue.templateID != collage.templateID else { return }
            record(oldValue, restoresCanvas: false)
        }
    }
    @Published private(set) var undoHistory: [HistoryEntry] = []
    @Published private(set) var redoHistory: [HistoryEntry] = []
    private var historyReady = false
    private var restoring = false
    private var editing = false
    private var editRecorded = false
    private func record(_ before: Collage, restoresCanvas: Bool) {
        if editing && editRecorded, let index = undoHistory.indices.last {
            undoHistory[index].after = collage
            undoHistory[index].restoresCanvas = undoHistory[index].restoresCanvas || restoresCanvas
        } else {
            undoHistory.append(HistoryEntry(collage: before, after: collage, restoresCanvas: restoresCanvas))
            if undoHistory.count > 30 { undoHistory.removeFirst() }
            editRecorded = editing
        }
        redoHistory.removeAll()
    }
    func beginEdit() { endEdit(); editing = true }
    func endEdit() { editing = false; editRecorded = false }
    func performEdit(_ update: (inout Collage) -> Void) {
        beginEdit(); update(&collage); endEdit()
    }
    func replaceCanvas(coalescing: Bool = false, _ update: (inout Collage) -> Void) {
        endEdit()
        let previous = collage
        restoring = true; update(&collage); restoring = false
        guard previous != collage else { return }
        record(previous, restoresCanvas: true)
        if !collage.layers.contains(where: { $0.id == selected }) { selected = nil }
    }
    func undo() {
        endEdit()
        guard let entry = undoHistory.popLast() else { return }
        let current = collage
        restore(entry, backwards: true)
        redoHistory.append(HistoryEntry(collage: collage, after: current, restoresCanvas: entry.restoresCanvas))
    }
    func redo() {
        endEdit()
        guard let entry = redoHistory.popLast() else { return }
        let current = collage
        restore(entry, backwards: false)
        undoHistory.append(HistoryEntry(collage: current, after: collage, restoresCanvas: entry.restoresCanvas))
    }
    private func restore(_ entry: HistoryEntry, backwards: Bool) {
        restoring = true
        let from = backwards ? entry.after : entry.collage
        let to = backwards ? entry.collage : entry.after
        var result = collage
        result.layers = to.layers
        result.templateID = to.templateID
        if entry.restoresCanvas {
            // Restore only properties changed by this action, retaining subsequent background edits.
            func restoreValue<T: Equatable>(_ key: WritableKeyPath<Collage, T>) {
                if from[keyPath: key] != to[keyPath: key], result[keyPath: key] == from[keyPath: key] {
                    result[keyPath: key] = to[keyPath: key]
                }
            }
            restoreValue(\.format); restoreValue(\.wallpaper); restoreValue(\.backdrop)
            restoreValue(\.wallpaperDesign); restoreValue(\.primary); restoreValue(\.secondary); restoreValue(\.paperTexture)
            restoreValue(\.backgroundPhoto); restoreValue(\.backgroundPhotoFile); restoreValue(\.backgroundCrop)
            if from.homeScreenGuide?.screenshot != to.homeScreenGuide?.screenshot {
                restoreValue(\.homeScreenGuide)
            }
        }
        collage = result
        restoring = false
        if !collage.layers.contains(where: { $0.id == selected }) { selected = nil }
        scheduleSave()
    }
    /// Three-way merge: an inspector may be open while a photo import finishes.
    func commitLayer(original: Collage, draft: Collage, id: UUID) {
        performEdit { current in
            let before = original.layers.first { $0.id == id }
            guard let edited = draft.layers.first(where: { $0.id == id }) else {
                current.layers.removeAll { $0.id == id }; return
            }
            if let index = current.layers.firstIndex(where: { $0.id == id }), let before {
                current.layers[index].mergeChanges(from: before, to: edited)
                let oldOrder = original.layers.map(\.id)
                let newOrder = draft.layers.map(\.id)
                if oldOrder != newOrder, let position = newOrder.firstIndex(of: id) {
                    let item = current.layers.remove(at: index)
                    if let next = newOrder.dropFirst(position + 1).first(where: { candidate in current.layers.contains { $0.id == candidate } }),
                       let target = current.layers.firstIndex(where: { $0.id == next }) { current.layers.insert(item, at: target) }
                    else { current.layers.append(item) }
                }
            } else if before == nil {
                let order = draft.layers.map(\.id)
                if let position = order.firstIndex(of: id),
                   let next = order.dropFirst(position + 1).first(where: { candidate in current.layers.contains { $0.id == candidate } }),
                   let target = current.layers.firstIndex(where: { $0.id == next }) { current.layers.insert(edited, at: target) }
                else { current.layers.append(edited) }
            }
        }
        selected = collage.layers.contains { $0.id == id } ? id : nil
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
                if ProcessInfo.processInfo.arguments.contains("--grid-fixture") {
                    collage = CollageTemplate.automaticGrid(count: 24, format: .portrait, wallpaper: WallpaperSize(),
                                                            spacingPercent: 0).makeCollage()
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
    func openLayoutCopy(_ layout: Collage) async -> Bool {
        guard let original = project else { return false }
        pendingSave?.cancel()
        guard await saveAsync(final: true) else { return false }
        let copy = CollageProject(name: original.name + " copy", collage: layout)
        do {
            try await ProjectDisk.shared.save(copy)
            endEdit()
            project = copy
            restoring = true
            collage = layout
            restoring = false
            selected = nil
            undoHistory.removeAll()
            redoHistory.removeAll()
            thumbnailStale = true
            return true
        } catch {
            message = "Could not create a copy. \(error.localizedDescription)"
            return false
        }
    }
    func saveTemplate(name: String) {
        let title = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty, !collage.layers.isEmpty else { return }
        let template = SavedTemplate(name: title, collage: collage)
        persistTemplates(customTemplates + [template])
    }
    func renameTemplate(id: String, name: String) {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        var updated = customTemplates
        if let index = updated.firstIndex(where: { $0.id == id }) { updated[index].name = name }
        persistTemplates(updated)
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
            await self?.saveAsync()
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
    @discardableResult func saveAsync(final: Bool = false) async -> Bool {
        guard !ProcessInfo.processInfo.arguments.contains("--uitesting"), var snapshot = project else { return true }
        let changed = snapshot.collage != collage
        if !changed && !final { return true }
        if changed { snapshot.collage = collage; snapshot.modified = Date() }
        do {
            if changed {
                try await ProjectDisk.shared.save(snapshot)
                // An earlier autosave may finish after opening a template copy.
                guard project?.id == snapshot.id else { return true }
                project = snapshot; thumbnailStale = true
            }
            if final && thumbnailStale {
                await DecodedImages.prepare(snapshot.collage, pixels: 1200)
                if let data = await snapshot.thumbnailData() { try await ProjectDisk.shared.writeThumbnail(data, project: snapshot); if project?.id == snapshot.id && collage == snapshot.collage { thumbnailStale = false } }
            }
            return true
        } catch { message = "Could not save this project. \(error.localizedDescription)"; return false }
    }
    private var thumbnailStale = false
    func moveSelected(toFront: Bool) {
        beginEdit(); defer { endEdit() }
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
        beginEdit(); defer { endEdit() }
        collage.layers.removeAll { $0.id == selected }; selected = nil
    }
}

