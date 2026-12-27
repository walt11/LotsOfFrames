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
    #if targetEnvironment(macCatalyst)
    private typealias ProjectSetup = DesktopSetup
    #else
    private typealias ProjectSetup = NewProjectFlow
    #endif
    private func templateBrowser(target: CanvasFormat?) -> some View {
        TemplateGallery(apply: { template, layout, _ in
            if target == nil { name = "" }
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
        }, wallpaper: target == .wallpaper ? wallpaperSize.clamped : .thisDevice, targetFormat: target)
    }
    #if targetEnvironment(macCatalyst)
    @State private var browseTemplates = false
    @AppStorage("desktopProjectList") private var listMode = false
    #endif
    var body: some View {
        #if targetEnvironment(macCatalyst)
        if let project = active {
            EditorView(project: project, closeProject: { active = nil })
        } else { library }
        #else
        library
        #endif
    }
    private var library: some View {
        NavigationStack {
            Group {
                #if targetEnvironment(macCatalyst)
                desktopLibrary
                #else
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
                        } label: { Image(systemName: "ellipsis").font(.title3).frame(width: 44, height: 44).background(.white, in: Circle()) }
                        .accessibilityLabel("Project library options")
                    }
                    Button { name = ""; templates = false; canvasFormat = .portrait; wallpaperSize = .thisDevice; creating = true } label: {
                        Label("New project", systemImage: "plus")
                    }.buttonStyle(StudioPrimaryButton())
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
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 155), spacing: 16)], spacing: 20) {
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
                #endif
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
            #if !targetEnvironment(macCatalyst)
            .fullScreenCover(item: $active, onDismiss: { reload() }) { project in EditorView(project: project) }
            #endif
            .sheet(isPresented: $creating, onDismiss: {
                if let project = pendingOpen { pendingOpen = nil; active = project }
            }) {
                NavigationStack {
                    ProjectSetup(name: $name, format: $canvasFormat, wallpaper: $wallpaperSize, blank: {
                        var collage = Collage(); collage.backdrop = .color; collage.primary = .white
                        create(collage)
                    }, template: { templates = true })
                        .disabled(savingNewProject)
                        .overlay { if savingNewProject { ProgressView("Creating project…").padding(24).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16)) } }
                        .interactiveDismissDisabled(savingNewProject)
                        .navigationTitle("New project")
                        .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { creating = false } } }
                        .navigationDestination(isPresented: $templates) {
                            templateBrowser(target: canvasFormat)
                                .navigationTitle("Templates")
                        }
                }
                #if targetEnvironment(macCatalyst)
                .desktopSheet(width: templates ? 960 : 740, height: templates ? 720 : 560)
                #endif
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
                if creating {
                    pendingOpen = project; templates = false; creating = false
                } else { active = project }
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

#if targetEnvironment(macCatalyst)
private extension ProjectsView {
    func newDesktopProject(_ format: CanvasFormat = .portrait, wallpaper: WallpaperSize? = nil) {
        name = ""
        templates = false
        canvasFormat = format
        wallpaperSize = wallpaper ?? .thisDevice
        creating = true
    }

    func libraryItem(_ label: String, _ icon: String, selected: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon).frame(width: 21)
                Text(label)
                Spacer()
            }.padding(.vertical, 4)
        }.buttonStyle(DeskButton(selected: selected))
    }

    var desktopLibrary: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 10) {
                    Image(systemName: "rectangle.3.group.fill").font(.system(size: 20))
                        .frame(width: 36, height: 36).foregroundStyle(.white)
                        .background(StudioDesign.accent, in: RoundedRectangle(cornerRadius: 9))
                    Text("LotsOfFrames").font(.system(size: 21, weight: .bold)).tracking(-0.6)
                }.padding(.vertical, 15).padding(.leading, 6)
                Button { newDesktopProject() } label: {
                    HStack { Label("New project", systemImage: "plus"); Spacer(); Text("⌘N").opacity(0.8) }
                        .padding(.vertical, 6)
                }.buttonStyle(DeskButton(strong: true)).keyboardShortcut("n")
                Desk.heading("Library").padding(.top, 25).padding(7)
                libraryItem("Projects", "rectangle.stack", selected: !browseTemplates) { browseTemplates = false }
                libraryItem("Templates", "square.grid.2x2", selected: browseTemplates) {
                    name = ""; browseTemplates = true; selecting = false; selectedProjects = []
                }
                libraryItem("Recently Deleted", "trash") { recovering = true }
                Spacer()
                Divider()
                libraryItem("Import backup…", "square.and.arrow.down") { importingBackup = true }
                if DesktopDelegate.updatesAvailable {
                    libraryItem("Check for Updates…", "arrow.down.circle") { DesktopDelegate.checkForUpdates() }
                }
            }.padding(16).frame(width: 242).background(Desk.paper)
            Divider()
            if browseTemplates {
                templateBrowser(target: nil)
            } else {
                VStack(spacing: 0) {
                    HStack(spacing: 12) {
                        Text("Projects").font(.system(size: 24, weight: .bold))
                        Spacer()
                        DeskSearch(prompt: "Search projects", text: $search).frame(maxWidth: 280)
                        Menu {
                            Button { sortByName = false } label: { Label("Last modified", systemImage: sortByName ? "clock" : "checkmark") }
                            Button { sortByName = true } label: { Label("Name", systemImage: sortByName ? "checkmark" : "textformat") }
                        } label: {
                            Label(sortByName ? "Name" : "Last modified", systemImage: "arrow.up.arrow.down")
                                .font(Desk.label).foregroundStyle(Desk.ink)
                        }
                        Divider().frame(height: 22)
                        Button { listMode.toggle() } label: { Image(systemName: listMode ? "square.grid.2x2" : "list.bullet") }
                            .buttonStyle(DeskButton()).help(listMode ? "Grid view" : "List view")
                    }.padding(.horizontal, 28).frame(height: 72)
                    Divider()
                    ScrollView {
                        VStack(alignment: .leading, spacing: 18) {
                            if search.isEmpty && !selecting {
                                HStack {
                                    Text("Start a project").font(.title3.bold())
                                    Spacer()
                                    PhoneWallpaperMenu { newDesktopProject(.wallpaper, wallpaper: $0) }
                                }
                                HStack(spacing: 12) {
                                    ForEach(CanvasFormat.allCases, id: \.self) { format in
                                        formatCard(format)
                                    }
                                }
                                Divider().padding(.vertical, 8)
                            }
                            HStack {
                                Text(selecting ? "\(selectedProjects.count) selected" : search.isEmpty ? "Your projects" : "Search results")
                                    .font(.title3.bold())
                                Spacer()
                                if selecting {
                                    Button(selectAllTitle) { selectedProjects = allVisibleSelected ? [] : visibleIDs }
                                    Button("Delete", systemImage: "trash", role: .destructive) { confirmBatchDelete = true }
                                        .disabled(selectedProjects.isEmpty)
                                }
                                if !projects.isEmpty {
                                    Button(selecting ? "Done" : "Select") { selecting.toggle(); selectedProjects = [] }
                                        .buttonStyle(DeskButton(bordered: true))
                                }
                            }
                            if loading {
                                ProgressView().frame(maxWidth: .infinity)
                            } else if projects.isEmpty {
                                starters
                            } else if visibleProjects.isEmpty {
                                ContentUnavailableView.search(text: search)
                            } else {
                                LazyVGrid(columns: listMode ? [GridItem(.flexible())] : [GridItem(.adaptive(minimum: 200, maximum: 320), spacing: 18)], spacing: listMode ? 4 : 20) {
                                    ForEach(visibleProjects) { desktopProject($0) }
                                }
                            }
                        }.padding(28)
                    }
                }
            }
        }.foregroundStyle(Desk.ink).background(.white)
            .disabled(savingNewProject)
            .overlay { if savingNewProject { ProgressView("Creating project…").padding(20).background(.regularMaterial) } }
    }

    func formatCard(_ format: CanvasFormat) -> some View {
        let ratio = format == .wallpaper ? WallpaperSize.thisDevice.ratio : format.ratio
        let size = format == .wallpaper ? WallpaperSize.thisDevice.size : CGSize(width: 1800, height: (1800 / ratio).rounded())
        return Button { newDesktopProject(format) } label: {
            VStack(spacing: 6) {
                ZStack {
                    RoundedRectangle(cornerRadius: 3).fill(.white)
                        .overlay(RoundedRectangle(cornerRadius: 3).stroke(StudioDesign.accent, lineWidth: 1.5))
                        .frame(width: 43 * min(ratio, 1), height: 43 / max(1, ratio))
                    Image(systemName: "plus").font(.system(size: 13, weight: .semibold)).foregroundStyle(StudioDesign.accent)
                }.frame(height: 54)
                Text(format == .wallpaper ? "Wallpaper" : format.rawValue).font(Desk.label)
                Text(Desk.pixels(size)).font(.system(size: 12)).foregroundStyle(Desk.muted).minimumScaleFactor(0.75)
            }.padding(.vertical, 12).frame(maxWidth: .infinity)
        }.buttonStyle(DeskButton(bordered: true)).help("New \(format.rawValue.lowercased()) project")
    }

    var starters: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Your saved projects will appear here. Try a layout to get started.").font(.body).foregroundStyle(Desk.muted)
            HStack(spacing: 16) {
                ForEach([CollageTemplate.monthly[0], .booksRead, CollageTemplate.decorative[2], CollageTemplate.photoPiles[0]]) { item in
                    Button {
                        name = ""
                        create(item.makeCollage(), fallbackName: item.name, keepFormat: true)
                    } label: {
                        VStack(alignment: .leading, spacing: 10) {
                            let draft = TemplatePreviews.collage(for: item, wallpaper: .thisDevice)
                            CanvasView(collage: .constant(draft), selected: .constant(nil), editing: false)
                                .aspectRatio(draft.canvasRatio, contentMode: .fit)
                                .shadow(color: .black.opacity(0.09), radius: 4, y: 2)
                                .padding(15).frame(maxWidth: .infinity).frame(height: 198)
                                .background(Desk.paper, in: RoundedRectangle(cornerRadius: 9))
                            Text(item.name).font(Desk.label).lineLimit(1)
                            Text(counted(item.slots.count, "photo") + " · " + item.format.rawValue)
                                .font(Desk.small).foregroundStyle(Desk.muted)
                        }.contentShape(Rectangle())
                    }.buttonStyle(.plain).hoverEffect(.highlight).help("Create from \(item.name)")
                }
            }
            Button("Browse all templates", systemImage: "arrow.right") { name = ""; browseTemplates = true }
                .buttonStyle(DeskButton(bordered: true))
        }
    }

    func desktopProject(_ project: CollageProject) -> some View {
        let selected = selectedProjects.contains(project.id)
        return HStack(alignment: .center, spacing: 2) {
            Button {
                if selecting {
                    if selected { selectedProjects.remove(project.id) } else { selectedProjects.insert(project.id) }
                } else { open(project) }
            } label: {
                let layout = listMode ? AnyLayout(HStackLayout(spacing: 14)) : AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
                layout {
                    ProjectThumbnail(project: project).padding(6)
                        .frame(maxWidth: listMode ? 58 : .infinity).frame(height: listMode ? 52 : 170)
                        .background(Desk.paper, in: RoundedRectangle(cornerRadius: 7))
                    Text(project.name).font(Desk.label).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
                    Text(project.modified, style: .date).font(Desk.small).foregroundStyle(Desk.muted)
                }.contentShape(Rectangle())
            }.buttonStyle(.plain)
            if selecting {
                Image(systemName: selected ? "checkmark.circle.fill" : "circle").foregroundStyle(StudioDesign.accent)
            } else {
                Menu { projectActions(project) } label: { Image(systemName: "ellipsis").frame(width: 30, height: 30) }
                    .accessibilityLabel("Actions for \(project.name)")
            }
        }.padding(9).background(selected ? Desk.selected : .white, in: RoundedRectangle(cornerRadius: 9))
            .overlay(RoundedRectangle(cornerRadius: 9).stroke(selected ? StudioDesign.accent : Desk.line))
            .contextMenu { if !selecting { projectActions(project) } }
    }
}
#endif
