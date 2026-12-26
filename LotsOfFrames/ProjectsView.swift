import SwiftUI
import UniformTypeIdentifiers

struct ProjectsView: View {
    @State private var search = ""
    @State private var sortByName = false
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
    @State private var recentlyRemoved: [UUID] = []
    @State private var changingLibrary = false
    @State private var selecting = false
    @State private var selectedProjects: Set<UUID> = []
    @State private var confirmBatchDelete = false
    @State private var recovering = false
    @State private var importingBackup = false
    @State private var backupShare: EditorView.ShareFile?
    @State private var backupURL: URL?
    @State private var loading = false
    @State private var savingNewProject = false
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("LotsOfFrames").font(.largeTitle.bold()).tracking(-1).accessibilityAddTraits(.isHeader)
                            Text("A space for your ideas.").foregroundStyle(.secondary)
                        }
                        Spacer()
                        Menu {
                            Button("Import backup", systemImage: "square.and.arrow.down") { importingBackup = true }
                            Button("Recently Deleted", systemImage: "trash") { recovering = true }
                            Toggle("Sort by name", isOn: $sortByName)
                            #if targetEnvironment(macCatalyst)
                            if DesktopDelegate.updatesAvailable {
                                Divider()
                                Button("Check for Updates…", systemImage: "arrow.down.circle") { DesktopDelegate.checkForUpdates() }
                            }
                            #endif
                        } label: { Image(systemName: "ellipsis").font(.title3).frame(width: 44, height: 44).background(.white, in: Circle()) }
                        .accessibilityLabel("Project library options")
                    }
                    Button { name = ""; templates = false; canvasFormat = .portrait; wallpaperSize = .thisDevice; creating = true } label: {
                        Label("New project", systemImage: "plus")
                    }.buttonStyle(StudioPrimaryButton())
                    #if targetEnvironment(macCatalyst)
                    .frame(maxWidth: 240).keyboardShortcut("n")
                    #endif
                    if !projects.isEmpty {
                        StudioSearch(prompt: "Search projects", text: $search)
                        HStack {
                            Text(selecting ? "\(selectedProjects.count) selected" : "Your projects").font(.title2.bold())
                            Spacer()
                            if selecting { Button("Done") { selecting = false; selectedProjects.removeAll() }.frame(minHeight: 44) }
                            else {
                                Text("\(visibleProjects.count)").foregroundStyle(.secondary)
                                Button("Select") { selecting = true }.frame(minHeight: 44).disabled(visibleProjects.isEmpty)
                            }
                        }
                        if selecting {
                            HStack {
                                Button(selectAllTitle) {
                                    selectedProjects = allVisibleSelected ? [] : visibleIDs
                                }.frame(minHeight: 44).disabled(visibleIDs.isEmpty)
                                Spacer()
                                Button("Delete (\(selectedProjects.count))", systemImage: "trash", role: .destructive) { confirmBatchDelete = true }.frame(minHeight: 44).disabled(selectedProjects.isEmpty)
                            }.font(.subheadline)
                        }
                    }
                    if loading { ProgressView("Loading projects…").frame(maxWidth: .infinity) }
                    if projects.isEmpty && !loading {
                        ContentUnavailableView("Your next idea starts here", systemImage: "rectangle.stack", description: Text("Create a collage or wallpaper. Your work saves automatically as you go."))
                    } else if visibleProjects.isEmpty && !loading {
                        ContentUnavailableView.search(text: search)
                    }
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: ProcessInfo.processInfo.isMacCatalystApp ? 215 : 155), spacing: 16)], spacing: 20) {
                        ForEach(visibleProjects) { project in
                            VStack(alignment: .leading, spacing: 0) {
                                Button {
                                    if selecting {
                                        if selectedProjects.contains(project.id) { selectedProjects.remove(project.id) }
                                        else { selectedProjects.insert(project.id) }
                                    } else { open(project) }
                                } label: {
                                    VStack(alignment: .leading, spacing: 12) {
                                        ProjectThumbnail(project: project)
                                            .frame(height: 185).frame(maxWidth: .infinity)
                                            .background(StudioDesign.workspace).clipShape(RoundedRectangle(cornerRadius: 14))
                                            .overlay(alignment: .topTrailing) {
                                                if selecting { Image(systemName: selectedProjects.contains(project.id) ? "checkmark.circle.fill" : "circle").font(.title2).background(.white, in: Circle()).padding(10) }
                                            }
                                        Text(project.name).font(.headline).foregroundStyle(StudioDesign.ink).lineLimit(2)
                                    }.contentShape(Rectangle())
                                }.buttonStyle(.plain).accessibilityLabel(project.name)
                                    .accessibilityValue(selecting ? (selectedProjects.contains(project.id) ? "Selected" : "Not selected") : "")
                                HStack {
                                    Text(project.modified, style: .date).font(.caption).foregroundStyle(.secondary)
                                    Spacer(minLength: 0)
                                    if !selecting {
                                        Menu { projectActions(project) } label: { Image(systemName: "ellipsis").frame(width: 44, height: 44) }.accessibilityLabel("Actions for \(project.name)")
                                    }
                                }
                            }.padding(12).background(.white, in: RoundedRectangle(cornerRadius: 20))
                                .overlay(RoundedRectangle(cornerRadius: 20).stroke(selectedProjects.contains(project.id) ? StudioDesign.accent : .clear, lineWidth: 2))
                                .contextMenu { if !selecting { projectActions(project) } }
                        }
                    }
                    Text("© \(String(Calendar.current.component(.year, from: Date()))) John Walter. All rights reserved.")
                        .font(.caption2).foregroundStyle(.secondary).frame(maxWidth: .infinity).padding(.top, 8)
                }.padding(24).frame(maxWidth: 1100).frame(maxWidth: .infinity)
            }
            .background(StudioDesign.workspace)
            .foregroundStyle(StudioDesign.ink)
            .toolbar(.hidden, for: .navigationBar)
            .disabled(changingLibrary)
            .onChange(of: visibleIDs) { _, ids in selectedProjects.formIntersection(ids) }
            .safeAreaInset(edge: .bottom) {
                if !recentlyRemoved.isEmpty {
                    HStack {
                        Text("Moved \(counted(recentlyRemoved.count, "project")) to Recently Deleted")
                        Spacer()
                        Button("Undo") { restoreLastDeletion() }.bold().frame(minHeight: 44)
                    }.padding(.horizontal).background(.regularMaterial)
                        .task(id: recentlyRemoved) {
                            do { try await Task.sleep(for: .seconds(8)) } catch { return }
                            recentlyRemoved = []
                        }
                }
            }
            .onChange(of: recovering) { _, open in if open { recentlyRemoved = [] } }
            .onAppear {
                #if targetEnvironment(macCatalyst)
                for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
                    scene.sizeRestrictions?.minimumSize = CGSize(width: 1040, height: 680)
                }
                #endif
                reload()
            }
            .sheet(isPresented: $recovering, onDismiss: { reload() }) { RecoveryView() }
            .sheet(item: $backupShare, onDismiss: {
                if let backupURL { try? FileManager.default.removeItem(at: backupURL) }; backupURL = nil
            }) { ActivitySheet(url: $0.url) }
            .fileImporter(isPresented: $importingBackup, allowedContentTypes: [.json]) { result in
                Task {
                    do {
                        let url = try result.get()
                        let access = url.startAccessingSecurityScopedResource()
                        defer { if access { url.stopAccessingSecurityScopedResource() } }
                        try await Task.detached { try CollageProject.importBackup(url) }.value
                        reload()
                    } catch { self.error = "Could not import backup. \(error.localizedDescription)" }
                }
            }
            .fullScreenCover(item: $active, onDismiss: { reload() }) { project in EditorView(project: project) }
            .sheet(isPresented: $creating, onDismiss: {
                if let project = pendingOpen { pendingOpen = nil; active = project }
            }) {
                NavigationStack {
                    NewProjectFlow(name: $name, format: $canvasFormat, wallpaper: $wallpaperSize, blank: {
                        var collage = Collage(); collage.backdrop = .color; collage.primary = .white
                        create(collage)
                    }, template: { templates = true })
                        .disabled(savingNewProject)
                        .overlay { if savingNewProject { ProgressView("Creating project…").padding(24).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16)) } }
                        .interactiveDismissDisabled(savingNewProject)
                        .navigationTitle("New project")
                        .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { creating = false } } }
                        .navigationDestination(isPresented: $templates) {
                            TemplateGallery(apply: { template, layout, _ in
                                create(layout, fallbackName: template.name, keepFormat: true)
                            }, customTemplates: customTemplates, deleteCustom: { id in
                                do {
                                    let updated = customTemplates.filter { $0.id != id }
                                    try SavedTemplate.store(updated)
                                    customTemplates = updated
                                } catch { self.error = error.localizedDescription }
                            }, renameCustom: { id, name in
                                do {
                                    var updated = customTemplates
                                    if let index = updated.firstIndex(where: { $0.id == id }) { updated[index].name = name }
                                    try SavedTemplate.store(updated); customTemplates = updated
                                } catch { self.error = error.localizedDescription }
                            }, wallpaper: canvasFormat == .wallpaper ? wallpaperSize.clamped : .thisDevice, targetFormat: canvasFormat)
                                .navigationTitle("Templates")
                        }
                }
            }
            .alert("Delete \(selectedProjects.count) projects?", isPresented: $confirmBatchDelete) {
                Button("Delete", role: .destructive) { deleteSelectedProjects() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("These projects will move to Recently Deleted, where you can restore them. Original templates are kept.")
            }
            .alert("Rename project", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
                TextField("Project name", text: $name)
                Button("Save") {
                    guard var project = renaming else { return }
                    project.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
                    Task { do { try await ProjectDisk.shared.save(project); reload() } catch { self.error = error.localizedDescription } }
                    renaming = nil
                }.disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                Button("Cancel", role: .cancel) { renaming = nil }
            }
            .alert("Delete project?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } })) {
                Button("Delete", role: .destructive) {
                    guard let project = deleting else { return }
                    removeProjects([project])
                    deleting = nil
                }
                Button("Cancel", role: .cancel) { deleting = nil }
            } message: { Text("This moves the project to Recently Deleted. You can restore it later.") }
            .alert("Projects", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("OK") { error = nil }
            } message: { Text(error ?? "") }
        }
        .preferredColorScheme(.light)
    }
    private var visibleProjects: [CollageProject] {
        let filtered = projects.filter { search.isEmpty || $0.name.localizedCaseInsensitiveContains(search) }
        return sortByName ? filtered.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending } : filtered.sorted { $0.modified > $1.modified }
    }
    private func deleteSelectedProjects() {
        removeProjects(visibleProjects.filter { selectedProjects.contains($0.id) })
    }
    private var visibleIDs: Set<UUID> { Set(visibleProjects.map(\.id)) }
    private var selectAllTitle: String {
        if allVisibleSelected { return "Deselect all" }
        if search.isEmpty { return "Select all" }
        return visibleProjects.count == 1 ? "Select 1 result" : "Select all \(visibleProjects.count) results"
    }
    private var allVisibleSelected: Bool { !visibleIDs.isEmpty && visibleIDs == selectedProjects }

    private func restoreLastDeletion() {
        let ids = recentlyRemoved
        recentlyRemoved = []
        changingLibrary = true
        Task {
            defer { changingLibrary = false; reload() }
            for id in ids {
                do { try await Task.detached { try CollageProject.restoreDeleted(CollageProject.deletedURL(id)) }.value }
                catch { self.error = "Could not restore a project. Check Recently Deleted. \(error.localizedDescription)" }
            }
        }
    }
    private func removeProjects(_ targets: [CollageProject]) {
        guard !changingLibrary, !targets.isEmpty else { return }
        changingLibrary = true
        recentlyRemoved = []
        Task {
            defer { changingLibrary = false }
            var removed: [UUID] = []
            var failed: [String] = []
            for project in targets {
                do { try await Task.detached { try project.delete() }.value; removed.append(project.id); selectedProjects.remove(project.id) }
                catch { failed.append(project.name) }
            }
            recentlyRemoved = removed
            reload()
            if failed.isEmpty { selecting = false; selectedProjects.removeAll() }
            else { error = "Could not delete: " + failed.joined(separator: ", ") }
        }
    }
    /// Both blank canvases and template previews use the chosen destination.
    private func create(_ collage: Collage, fallbackName: String = "Untitled project", keepFormat: Bool = false) {
        guard !savingNewProject else { return }
        savingNewProject = true
        let title = name.trimmingCharacters(in: .whitespacesAndNewlines)
        var editable = collage
        if !keepFormat { editable.changeCanvas(to: canvasFormat, wallpaper: wallpaperSize.clamped) }
        if editable.format != .wallpaper { editable.wallpaper = nil }
        editable.convertToFreeform()
        let project = CollageProject(name: title.isEmpty ? fallbackName : title, collage: editable)
        Task {
            defer { savingNewProject = false }
            do {
                try await ProjectDisk.shared.save(project)
                pendingOpen = project; templates = false; creating = false
            } catch { self.error = error.localizedDescription }
        }
    }
    @ViewBuilder private func projectActions(_ project: CollageProject) -> some View {
        Button("Select", systemImage: "checkmark.circle") {
            selectedProjects = [project.id]; selecting = true
        }
        Button("Rename", systemImage: "pencil") { name = project.name; renaming = project }
        Button("Duplicate", systemImage: "plus.square.on.square") {
            Task {
                do {
                    try await Task.detached {
                        var copy = try CollageProject.load(from: project.url)
                        copy.id = UUID(); copy.name += " copy"; copy.modified = Date()
                        try copy.save()
                        try? FileManager.default.copyItem(at: project.thumbnailURL, to: copy.thumbnailURL)
                    }.value
                    reload()
                } catch { self.error = error.localizedDescription }
            }
        }
        Button("Export project backup", systemImage: "square.and.arrow.up") {
            Task {
                do {
                    let url = try await Task.detached { try project.exportBackup() }.value
                    backupURL = url; backupShare = EditorView.ShareFile(url: url)
                } catch { self.error = error.localizedDescription }
            }
        }
        Button("Delete project", systemImage: "trash", role: .destructive) { deleting = project }
    }
    private func open(_ project: CollageProject) {
        guard !loading else { return }
        loading = true
        Task {
            defer { loading = false }
            do { active = try await Task.detached { try CollageProject.load(from: project.url) }.value }
            catch { self.error = "This project could not be opened. \(error.localizedDescription)" }
        }
    }
    private func reload() {
        loading = true
        Task {
            defer { loading = false }
            do {
                let result = try await Task.detached { try CollageProject.listProjects() }.value
                projects = result.0
                customTemplates = try await Task.detached { try SavedTemplate.load() }.value
                if !result.1.isEmpty { error = result.1.joined(separator: "\n") }
            } catch { self.error = error.localizedDescription }
        }
    }

}

struct CanvasSizePreview: View {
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
                let height = max(1, min(170.0, max(1, proxy.size.width) / max(0.001, ratio)))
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
    @State private var image: UIImage?
    var body: some View {
        Group {
            if let image { Image(uiImage: image).resizable().scaledToFit() }
            else { Image(systemName: "photo.on.rectangle.angled").font(.largeTitle).foregroundStyle(.secondary) }
        }.task(id: project.modified) {
            if let thumbnail = await Task.detached(operation: { () -> UIImage? in
                guard let data = try? Data(contentsOf: project.thumbnailURL) else { return nil }
                return ImagePipeline.thumbnail(data, pixels: 800)
            }).value { if !Task.isCancelled { image = thumbnail }; return }
            guard let full = try? await Task.detached(operation: { try CollageProject.load(from: project.url) }).value, !Task.isCancelled else { return }
            await DecodedImages.prepare(full.collage, pixels: 1200)
            if let data = await full.thumbnailData(), !Task.isCancelled {
                image = UIImage(data: data)
                try? await ProjectDisk.shared.writeThumbnail(data, project: project)
            }
        }.onDisappear { image = nil }
    }
}

struct RecoveryView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var projects: [DeletedProjectSummary] = []
    @State private var error: String?
    @State private var deleting: DeletedProjectSummary?
    var body: some View {
        NavigationStack {
            List {
                Text("Deleted projects stay here until you restore them or permanently delete them.").font(.caption).foregroundStyle(.secondary)
                ForEach(projects) { project in
                    VStack(alignment: .leading) {
                        Text(project.name).font(.headline)
                        HStack {
                            Button("Restore") { restore(project) }.buttonStyle(.borderless)
                            Spacer()
                            Button("Delete permanently", role: .destructive) { deleting = project }.buttonStyle(.borderless)
                        }
                    }
                }
                if projects.isEmpty { Text("No deleted projects") }
            }.navigationTitle("Recently Deleted")
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
                .task { await reload() }
                .alert("Permanently delete this project?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } })) {
                    Button("Delete permanently", role: .destructive) {
                        guard let project = deleting else { return }
                        Task {
                            do { try await Task.detached { try FileManager.default.removeItem(at: project.archiveURL ?? CollageProject.deletedURL(project.id)) }.value; await reload() }
                            catch { self.error = error.localizedDescription }
                        }
                        deleting = nil
                    }
                    Button("Cancel", role: .cancel) { deleting = nil }
                } message: { Text("This cannot be undone.") }
                .alert("Recovery", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) { Button("OK") { error = nil } } message: { Text(error ?? "") }
        }
    }
    private func restore(_ project: DeletedProjectSummary) {
        Task {
            do { try await Task.detached { try CollageProject.restoreDeleted(project.archiveURL ?? CollageProject.deletedURL(project.id)) }.value; await reload() }
            catch { self.error = error.localizedDescription }
        }
    }
    private func reload() async {
        do {
            projects = try await Task.detached {
                guard FileManager.default.fileExists(atPath: CollageProject.trashDirectory.path) else { return [DeletedProjectSummary]() }
                return try FileManager.default.contentsOfDirectory(at: CollageProject.trashDirectory, includingPropertiesForKeys: nil)
                    .filter { ["json", "deleted"].contains($0.pathExtension) }.map { url in
                        let metadata = url.pathExtension == "deleted" ? url.appending(path: "project.json") : url
                        var item = try JSONDecoder().decode(DeletedProjectSummary.self, from: Data(contentsOf: metadata))
                        item.archiveURL = url; return item
                    }.sorted { $0.modified > $1.modified }
            }.value
        } catch { self.error = error.localizedDescription }
    }
}
