import SwiftUI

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

struct ProjectsView: View {
    @State private var projects: [CollageProject] = []
    @State private var active: CollageProject?
    @State private var creating = false
    @State private var pendingOpen: CollageProject?
    @State private var name = ""
    @State private var templates = false
    @State private var canvasFormat = CanvasFormat.portrait
    @State private var wallpaperSize = WallpaperSize.thisDevice
    @State private var customTemplates: [SavedTemplate] = []
    @State private var error: String?
    @State private var renaming: CollageProject?
    @State private var deleting: CollageProject?
    @State private var selecting = false
    @State private var selectedProjects: Set<UUID> = []
    @State private var confirmBatchDelete = false
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("LotsOfFrames")
                            .font(.system(size: 34, weight: .regular, design: .serif))
                            .accessibilityAddTraits(.isHeader)
                        Text("Your photos. Your space.").font(.subheadline).foregroundStyle(.secondary)
                    }
                    Button { name = ""; canvasFormat = .portrait; wallpaperSize = .thisDevice; creating = true } label: {
                        Label("New project", systemImage: "plus.circle.fill")
                            .font(.headline).frame(maxWidth: .infinity).padding(20)
                            .foregroundStyle(.white).background(Color.accentColor, in: RoundedRectangle(cornerRadius: 18))
                    }
                    if projects.isEmpty {
                        ContentUnavailableView("Make something personal", systemImage: "photo.on.rectangle.angled", description: Text("Start with a blank canvas or choose a template. Your projects save automatically on this device."))
                    }
                    if !projects.isEmpty {
                        HStack {
                            Text(selecting ? "\(selectedProjects.count) selected" : "Your projects").font(.title2.bold())
                            Spacer()
                            if selecting {
                                Button("Done") { selecting = false; selectedProjects.removeAll() }
                            }
                        }
                        if selecting {
                            HStack {
                                Button(selectedProjects.count == projects.count ? "Deselect all" : "Select all") {
                                    selectedProjects = selectedProjects.count == projects.count ? [] : Set(projects.map(\.id))
                                }
                                Spacer()
                                Button("Delete (\(selectedProjects.count))", systemImage: "trash", role: .destructive) { confirmBatchDelete = true }
                                    .disabled(selectedProjects.isEmpty)
                            }.font(.subheadline)
                        }
                    }
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 150))], spacing: 18) {
                        ForEach(projects) { project in
                            Button {
                                if selecting {
                                    if selectedProjects.contains(project.id) { selectedProjects.remove(project.id) }
                                    else { selectedProjects.insert(project.id) }
                                } else { open(project) }
                            } label: {
                                VStack(alignment: .leading, spacing: 8) {
                                    ProjectThumbnail(project: project)
                                        .frame(height: 170).frame(maxWidth: .infinity)
                                        .background(.white).clipShape(RoundedRectangle(cornerRadius: 12))
                                    HStack(alignment: .top) {
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(project.name).font(.headline).foregroundStyle(Color(red: 0.16, green: 0.17, blue: 0.18)).lineLimit(2)
                                            Text(project.modified, style: .date).font(.caption).foregroundStyle(Color(red: 0.36, green: 0.37, blue: 0.39))
                                        }
                                        Spacer(minLength: 0)
                                        if !selecting {
                                            Menu { projectActions(project) } label: {
                                                Image(systemName: "ellipsis.circle").font(.title3).frame(width: 36, height: 36)
                                            }.accessibilityLabel("Actions for \(project.name)")
                                        }
                                    }
                                }.padding(12).background(.white, in: RoundedRectangle(cornerRadius: 18))
                                     .overlay { RoundedRectangle(cornerRadius: 18).stroke(selectedProjects.contains(project.id) ? Color.accentColor : Color.black.opacity(0.12), lineWidth: selectedProjects.contains(project.id) ? 3 : 1) }
                                    .overlay(alignment: .topTrailing) {
                                        if selecting {
                                            Image(systemName: selectedProjects.contains(project.id) ? "checkmark.circle.fill" : "circle")
                                                .font(.title2).foregroundStyle(Color.accentColor)
                                                .background(.white, in: Circle()).padding(8)
                                        }
                                    }
                            }.buttonStyle(.plain)
                                .accessibilityValue(selecting ? (selectedProjects.contains(project.id) ? "Selected" : "Not selected") : "")
                                .contextMenu { if !selecting { projectActions(project) } }
                        }
                    }
                    Text("© \(String(Calendar.current.component(.year, from: Date()))) John Walter. All rights reserved.")
                        .font(.system(size: 10))
                        .foregroundStyle(Color(red: 0.36, green: 0.37, blue: 0.39))
                        .frame(maxWidth: .infinity)
                }.padding(20)
            }
            .background(Color(red: 0.95, green: 0.95, blue: 0.94))
            .foregroundStyle(Color(red: 0.16, green: 0.17, blue: 0.18))
            .toolbar(.hidden, for: .navigationBar)
            .onAppear { reload() }
            .fullScreenCover(item: $active, onDismiss: { reload() }) { project in EditorView(project: project) }
            .sheet(isPresented: $creating, onDismiss: {
                if let project = pendingOpen { pendingOpen = nil; active = project }
            }) {
                NavigationStack {
                    Form {
                        Section("Project name") { TextField("Untitled project", text: $name) }
                        Section("Canvas size") {
                            Picker("Format", selection: $canvasFormat) {
                                ForEach(CanvasFormat.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                            }
                            if canvasFormat == .wallpaper { WallpaperControls(size: $wallpaperSize) }
                            CanvasSizePreview(format: canvasFormat, wallpaper: wallpaperSize)
                            if canvasFormat == .wallpaper {
                                NavigationLink {
                                    WallpaperSetupHelp()
                                        .navigationTitle("Wallpaper alignment")
                                        .navigationBarTitleDisplayMode(.inline)
                                } label: {
                                    Label("Wallpaper alignment tips", systemImage: "info.circle")
                                }
                            }
                        }
                        Section {
                            Button("Blank canvas", systemImage: "rectangle") {
                                var collage = Collage(); collage.backdrop = .color; collage.primary = .white
                                create(collage)
                            }
                            Button("Choose a template", systemImage: "square.grid.2x2") { templates = true }
                        } header: { Text("Start with") } footer: {
                            Text(canvasFormat == .wallpaper ? "Templates keep their own shape. iPhone wallpaper templates use the dimensions above." : "Templates keep their own shape. You can change the canvas size later in the editor’s Background panel.")
                        }
                    }.scrollDismissesKeyboard(.interactively)
                        .navigationTitle("New project")
                        .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { creating = false } } }
                        .navigationDestination(isPresented: $templates) {
                            TemplateGallery(apply: { template, size in
                                create(template.makeCollage(wallpaper: size), fallbackName: template.name, keepFormat: true)
                            }, customTemplates: customTemplates, deleteCustom: { id in
                                do {
                                    let updated = customTemplates.filter { $0.id != id }
                                    try SavedTemplate.store(updated)
                                    customTemplates = updated
                                } catch { self.error = error.localizedDescription }
                            }, hasContent: false, wallpaper: canvasFormat == .wallpaper ? wallpaperSize.clamped : .thisDevice)
                                .navigationTitle("Templates")
                        }
                }
            }
            .alert("Delete \(selectedProjects.count) projects?", isPresented: $confirmBatchDelete) {
                Button("Delete", role: .destructive) { deleteSelectedProjects() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("These projects and their photos will be permanently removed from this device. Original templates are kept.")
            }
            .alert("Rename project", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
                TextField("Project name", text: $name)
                Button("Save") {
                    guard var project = renaming else { return }
                    project.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
                    do { try project.save(); reload() } catch { self.error = error.localizedDescription }
                    renaming = nil
                }.disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                Button("Cancel", role: .cancel) { renaming = nil }
            }
            .alert("Delete project?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } })) {
                Button("Delete", role: .destructive) {
                    guard let project = deleting else { return }
                    do { try project.delete(); reload() } catch { self.error = error.localizedDescription }
                    deleting = nil
                }
                Button("Cancel", role: .cancel) { deleting = nil }
            } message: { Text("This removes this saved project from this device. Original templates are kept.") }
            .alert("Projects", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("OK") { error = nil }
            } message: { Text(error ?? "") }
        }
        .preferredColorScheme(.light)
    }
    private func deleteSelectedProjects() {
        var failed: [String] = []
        for project in projects where selectedProjects.contains(project.id) {
            do {
                try project.delete()
                selectedProjects.remove(project.id)
            } catch { failed.append(project.name) }
        }
        reload()
        if failed.isEmpty { selecting = false; selectedProjects.removeAll() }
        else { error = "Could not delete: " + failed.joined(separator: ", ") + ". Please try again." }
    }
    /// Blank canvases use the chosen size. Templates keep the shape shown in the gallery.
    private func create(_ collage: Collage, fallbackName: String = "Untitled project", keepFormat: Bool = false) {
        let title = name.trimmingCharacters(in: .whitespacesAndNewlines)
        var editable = collage
        if !keepFormat { editable.changeCanvas(to: canvasFormat, wallpaper: wallpaperSize.clamped) }
        if editable.format != .wallpaper { editable.wallpaper = nil }
        editable.convertToFreeform()
        let project = CollageProject(name: title.isEmpty ? fallbackName : title, collage: editable)
        do {
            try project.save(); try? project.saveThumbnail()
            pendingOpen = project; templates = false; creating = false
        } catch { self.error = error.localizedDescription }
    }
    @ViewBuilder private func projectActions(_ project: CollageProject) -> some View {
        Button("Select", systemImage: "checkmark.circle") {
            selectedProjects = [project.id]; selecting = true
        }
        Button("Rename", systemImage: "pencil") { name = project.name; renaming = project }
        Button("Duplicate", systemImage: "plus.square.on.square") {
            do {
                var copy = try CollageProject.load(from: project.url)
                copy.id = UUID(); copy.name += " copy"; copy.modified = Date()
                try copy.save()
                try? FileManager.default.copyItem(at: project.thumbnailURL, to: copy.thumbnailURL)
                reload()
            } catch { self.error = error.localizedDescription }
        }
        Button("Delete project", systemImage: "trash", role: .destructive) { deleting = project }
    }
    private func open(_ project: CollageProject) {
        do { active = try CollageProject.load(from: project.url) }
        catch { self.error = "This project could not be opened. \(error.localizedDescription)" }
    }
    private func reload() {
        do {
            let fm = FileManager.default
            try fm.createDirectory(at: CollageProject.directory, withIntermediateDirectories: true)
            let marker = CollageProject.directory.appending(path: ".draft-migrated")
            let legacy = URL.documentsDirectory.appending(path: "collage-draft.json")
            if !fm.fileExists(atPath: marker.path) {
                if fm.fileExists(atPath: legacy.path) {
                    var collage = try JSONDecoder().decode(Collage.self, from: Data(contentsOf: legacy))
                    collage.convertToFreeform()
                    try CollageProject(name: "My collage", collage: collage).save()
                }
                try Data().write(to: marker, options: .atomic)
            }
            // A damaged file should not hide the rest of the projects.
            var unreadable: [String] = []
            projects = try fm.contentsOfDirectory(at: CollageProject.directory, includingPropertiesForKeys: nil)
                .filter { $0.pathExtension == "json" }
                .compactMap { url in
                    do { return try CollageProject.load(from: url, photos: false) }
                    catch { unreadable.append(url.lastPathComponent); return nil }
                }
                .sorted { $0.modified > $1.modified }
            // Projects saved before thumbnails existed get one the first time they are listed.
            for project in projects where !fm.fileExists(atPath: project.thumbnailURL.path) {
                if let full = try? CollageProject.load(from: project.url) {
                    try? full.saveThumbnail()
                    if full.collage.layers.contains(where: { $0.photo != nil }) || full.collage.backgroundPhoto != nil { try? full.save() }
                }
            }
            ProjectThumbnail.invalidate()
            customTemplates = try SavedTemplate.load()
            if !unreadable.isEmpty {
                error = unreadable.count == 1 ? "One project could not be opened and is hidden." : "\(unreadable.count) projects could not be opened and are hidden."
            }
        } catch { self.error = error.localizedDescription }
    }
}

private struct CanvasSizePreview: View {
    let format: CanvasFormat
    let wallpaper: WallpaperSize
    private var ratio: CGFloat { format == .wallpaper ? wallpaper.ratio : format.ratio }
    private var dimensions: String {
        let width = format == .wallpaper ? wallpaper.clamped.width : 1800
        let height = format == .wallpaper ? wallpaper.clamped.height : Int((1800 / ratio).rounded())
        return "\(width) × \(height) pixels"
    }
    private var explanation: String {
        switch format {
        case .square: "1:1 · Equal width and height, ideal for a balanced collage."
        case .portrait: "4:5 · A vertical canvas with room for portraits and stacked photos."
        case .story: "9:16 · A tall canvas for stories and vertical sharing."
        case .landscape: "4:3 · A wide canvas for scenery and side-by-side photos."
        case .wallpaper: "Matches your chosen device dimensions for a full-screen wallpaper."
        }
    }
    var body: some View {
        VStack(spacing: 12) {
            GeometryReader { proxy in
                let height = min(170.0, proxy.size.width / ratio)
                let width = height * ratio
                ZStack {
                    RoundedRectangle(cornerRadius: format == .wallpaper ? 16 : 4)
                        .fill(Color(red: 0.93, green: 0.88, blue: 0.80))
                    VStack(spacing: 8) {
                        if format == .wallpaper { Capsule().fill(.black.opacity(0.65)).frame(width: 28, height: 7) }
                        Spacer(minLength: 0)
                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.system(size: 30, weight: .light))
                        Text(format.rawValue).font(.caption.weight(.semibold)).multilineTextAlignment(.center)
                        Spacer(minLength: 0)
                    }.padding(10).foregroundStyle(Color(red: 0.29, green: 0.24, blue: 0.20))
                    RoundedRectangle(cornerRadius: format == .wallpaper ? 16 : 4)
                        .stroke(Color.black.opacity(0.25), lineWidth: format == .wallpaper ? 3 : 1)
                }.frame(width: width, height: height)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }.frame(height: 180)
            Text(dimensions).font(.subheadline.monospacedDigit().weight(.semibold))
            Text(explanation).font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }.frame(maxWidth: .infinity).padding(.vertical, 8)
        .accessibilityElement(children: .combine)
    }
}

/// Shows the saved thumbnail, so the Projects list never decodes full-size photos.
private struct ProjectThumbnail: View {
    let project: CollageProject
    private static let cache = NSCache<NSString, UIImage>()
    static func invalidate() { cache.removeAllObjects() }
    private var image: UIImage? {
        let key = project.thumbnailURL.path as NSString
        if let image = Self.cache.object(forKey: key) { return image }
        guard let image = UIImage(contentsOfFile: project.thumbnailURL.path) else { return nil }
        Self.cache.setObject(image, forKey: key)
        return image
    }
    var body: some View {
        if let image {
            Image(uiImage: image).resizable().scaledToFit()
        } else {
            Image(systemName: "photo.on.rectangle.angled").font(.largeTitle).foregroundStyle(.secondary)
        }
    }
}
