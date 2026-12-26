import SwiftUI
import PhotosUI

struct BackgroundSession: View {
    @State var draft: Collage
    let cancel: () -> Void
    let apply: (Collage) -> Void
    @State private var item: PhotosPickerItem?
    @State private var loading = false
    @State private var failed = false
    var body: some View {
        #if targetEnvironment(macCatalyst)
        let layout = AnyLayout(HStackLayout(spacing: 0))
        #else
        let layout = AnyLayout(VStackLayout(spacing: 0))
        #endif
        return layout {
            CanvasView(collage: .constant(draft), selected: .constant(nil), editing: false)
                .aspectRatio(draft.canvasRatio, contentMode: .fit)
                #if targetEnvironment(macCatalyst)
                .shadow(color: .black.opacity(0.12), radius: 10, y: 3)
                .padding(26).frame(width: 350, height: nil).frame(maxHeight: .infinity)
                .background(Desk.paper)
                #else
                .frame(maxHeight: 118).padding(.vertical, 6)
                #endif
                .accessibilityElement(children: .ignore).accessibilityLabel("Background preview")
            #if targetEnvironment(macCatalyst)
            Divider()
            #endif
            BackgroundStudio(collage: $draft, backgroundItem: $item, importing: loading)
        }
        .background(StudioDesign.workspace)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Cancel", action: cancel) }
            ToolbarItem(placement: .confirmationAction) {
                Button("Apply") { apply(draft) }
                    .disabled(loading || (draft.backdrop == .photo && draft.backgroundPhoto == nil))
            }
        }
        .overlay { if loading { ProgressView("Loading photo…").padding().background(.regularMaterial) } }
        .task(id: item) {
            guard let item else { return }
            loading = true
            defer { loading = false; self.item = nil }
            do {
                guard let raw = try await item.loadTransferable(type: Data.self) else { throw CocoaError(.fileReadCorruptFile) }
                let data = try await ImagePipeline.load(raw)
                try Task.checkCancellation()
                draft.backgroundPhoto = data
                draft.backgroundCrop = nil
                draft.backdrop = .photo
            } catch { if !Task.isCancelled { failed = true } }
        }
        .alert("Could not load photo", isPresented: $failed) { Button("OK") {} }
    }
}

struct BackgroundStudio: View {
    @Binding var collage: Collage
    @Binding var backgroundItem: PhotosPickerItem?
    let importing: Bool
    @State private var collection = "Everyday"
    @State private var search = ""
    private var designs: [WallpaperDesign] {
        WallpaperDesign.all.filter { (search.isEmpty ? $0.collection == collection : $0.name.localizedCaseInsensitiveContains(search) || $0.collection.localizedCaseInsensitiveContains(search) || $0.border?.label.localizedCaseInsensitiveContains(search) == true) }
    }
    private var crop: Binding<PhotoCrop> {
        Binding(get: { var value = collage.backgroundCrop ?? PhotoCrop(); value.fixedRatio = collage.canvasRatio; return value }, set: { collage.backgroundCrop = $0 })
    }
    private let palettes: [(Paint, Paint)] = [(.cream,.peach), (Paint(0.90,0.94,0.91),Paint(0.42,0.60,0.53)), (Paint(0.88,0.93,0.97),Paint(0.42,0.57,0.72)), (Paint(0.96,0.88,0.90),Paint(0.66,0.40,0.51)), (.white,.ink)]
    var body: some View {
        VStack(spacing: 0) {
            Picker("Background", selection: $collage.backdrop) {
                Text("Designs").tag(Backdrop.designs)
                Text("Color").tag(Backdrop.color)
                Text("Gradient").tag(Backdrop.gradient)
                Text("Photo").tag(Backdrop.photo)
            }.pickerStyle(.segmented).padding(20).disabled(importing)
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if collage.backdrop == .designs { designBrowser }
                    else if collage.backdrop == .photo { photoEditor }
                    else { colorEditor }
                }.padding(.horizontal, 20).padding(.bottom, 24).frame(maxWidth: 900).frame(maxWidth: .infinity)
            }
        }.background(StudioDesign.workspace)
            .onChange(of: collage.backdrop) { _, value in
                if value == .designs && collage.wallpaperDesign == nil {
                    let design = WallpaperDesign.all[0]
                    collage.wallpaperDesign = design.id; collage.primary = design.base; collage.secondary = design.accent
                }
            }
            .onAppear { collection = WallpaperDesign.find(collage.wallpaperDesign).collection }
    }
    private var designBrowser: some View {
        VStack(alignment: .leading, spacing: 18) {
            JournalBorderPicker(collage: $collage)
            #if targetEnvironment(macCatalyst)
            HStack {
                DeskSearch(prompt: "Search \(WallpaperDesign.all.count) wallpapers", text: $search)
                Menu {
                    ForEach(WallpaperDesign.collections, id: \.self) { item in
                        Button { collection = item; search = "" } label: {
                            if item == collection { Label(item, systemImage: "checkmark") } else { Text(item) }
                        }
                    }
                } label: {
                    Label(collection, systemImage: "line.3.horizontal.decrease.circle").font(Desk.label)
                }
            }
            #else
            StudioSearch(prompt: "Search \(WallpaperDesign.all.count) wallpapers", text: $search)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(WallpaperDesign.collections, id: \.self) { item in
                        Button { collection = item; search = "" } label: {
                            Text(item).font(.subheadline.weight(.medium)).padding(.horizontal, 14).padding(.vertical, 10)
                                .background(collection == item ? StudioDesign.accent : .white, in: Capsule())
                                .foregroundStyle(collection == item ? .white : StudioDesign.ink)
                        }.accessibilityIdentifier("wallpaperCollection-" + item)
                    }
                }
            }
            #endif
            DisclosureGroup {
                HStack(spacing: 16) {
                    WallpaperDesignView(design: WallpaperDesign.find(collage.wallpaperDesign), base: collage.primary.color, accent: collage.secondary.color)
                        .frame(width: 74, height: 110).clipShape(RoundedRectangle(cornerRadius: 10))
                    VStack(spacing: 16) {
                        ColorPicker("Background", selection: paintBinding($collage.primary), supportsOpacity: false)
                        ColorPicker("Pattern", selection: paintBinding($collage.secondary), supportsOpacity: false)
                    }
                }.padding(.top, 12)
            } label: {
                Label("Customize selected design", systemImage: "paintpalette").font(.subheadline.weight(.semibold))
            }.padding(16).background(.white, in: RoundedRectangle(cornerRadius: 16))
            Text(search.isEmpty ? "\(collection) · \(designs.count) designs" : "\(designs.count) results").font(.headline)
            if designs.isEmpty { ContentUnavailableView.search(text: search) }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 135), spacing: 14)], spacing: 20) {
                ForEach(designs) { design in
                    let selected = WallpaperDesign.find(collage.wallpaperDesign).id == design.id
                    Button {
                        if design.border == nil || WallpaperDesign.find(collage.wallpaperDesign).border == nil {
                            collage.primary = design.base
                            collage.secondary = design.accent
                        }
                        collage.wallpaperDesign = design.id
                    } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            WallpaperDesignView(design: design, base: selected ? collage.primary.color : design.base.color, accent: selected ? collage.secondary.color : design.accent.color)
                                .frame(height: 190).clipShape(RoundedRectangle(cornerRadius: 16))
                                .overlay(RoundedRectangle(cornerRadius: 16).stroke(selected ? StudioDesign.accent : .clear, lineWidth: 3))
                                .overlay(alignment: .bottomTrailing) { if selected { Image(systemName: "checkmark.circle.fill").font(.title2).foregroundStyle(.white, StudioDesign.accent).padding(10) } }
                            Text(design.name).font(.subheadline.weight(.medium)).foregroundStyle(StudioDesign.ink).lineLimit(2)
                        }
                    }.buttonStyle(.plain).accessibilityLabel(design.name).accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
        }
    }
    private var colorEditor: some View {
        VStack(alignment: .leading, spacing: 20) {
            ZStack {
                if collage.backdrop == .gradient { LinearGradient(colors: [collage.primary.color,collage.secondary.color], startPoint: .topLeading, endPoint: .bottomTrailing) }
                else { collage.primary.color; if let texture = collage.paperTexture { PaperTextureView(texture: texture) } }
            }.frame(height: 200).clipShape(RoundedRectangle(cornerRadius: 20))
            Text("Choose your palette").font(.title2.bold())
            HStack(spacing: 12) {
                ForEach(palettes.indices, id: \.self) { index in
                    Button { collage.primary = palettes[index].0; if collage.backdrop == .gradient { collage.secondary = palettes[index].1 } } label: {
                        Circle().fill(LinearGradient(colors: [palettes[index].0.color, collage.backdrop == .gradient ? palettes[index].1.color : palettes[index].0.color], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 44,height:44).overlay(Circle().stroke(.black.opacity(0.12)))
                    }.accessibilityLabel("Color preset \(index + 1)")
                }
            }
            VStack(spacing: 18) {
                ColorPicker(collage.backdrop == .gradient ? "First color" : "Background color", selection: paintBinding($collage.primary), supportsOpacity: false)
                if collage.backdrop == .gradient { ColorPicker("Second color", selection: paintBinding($collage.secondary), supportsOpacity: false) }
                else {
                    Picker("Paper texture", selection: Binding(get: { collage.paperTexture ?? .plain }, set: { collage.paperTexture = $0 })) {
                        ForEach(PaperTexture.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                }
            }.padding(18).background(.white, in: RoundedRectangle(cornerRadius: 18))
        }
    }
    private var photoEditor: some View {
        VStack(alignment: .leading, spacing: 20) {
            PhotosPicker(selection: $backgroundItem, matching: .images) {
                Label(importing ? "Loading photo…" : collage.backgroundPhoto == nil ? "Choose background photo" : "Replace background photo", systemImage: "photo.badge.plus")
            }.buttonStyle(StudioPrimaryButton()).disabled(importing)
            if let image = DecodedImages.image(collage.backgroundPhoto, key: "background") {
                PhotoCropPreview(image: image, crop: crop, previewWidth: 300, previewHeight: 260).frame(maxWidth: .infinity)
                Text("Use Zoom to resize. Drag to position.").font(.subheadline).foregroundStyle(.secondary)
                PhotoCropEditor(image: image, crop: crop).controls
            } else {
                ContentUnavailableView("Your photo, edge to edge", systemImage: "photo", description: Text("Choose a photo to fill the background, then crop it to fit your canvas."))
            }
        }
    }
}

struct JournalBorderPicker: View {
    @Binding var collage: Collage

    var body: some View {
        if collage.backdrop == .designs, WallpaperDesign.find(collage.wallpaperDesign).border != nil {
            VStack(alignment: .leading, spacing: 8) {
                Text("Background pattern").font(.headline)
                HStack(spacing: 4) {
                    ForEach(WallpaperDesign.journals) { design in
                        if let border = design.border {
                            let selected = collage.wallpaperDesign == design.id
                            Button {
                                collage.wallpaperDesign = design.id
                            } label: {
                                VStack(spacing: 6) {
                                    Image(systemName: border.symbol).font(.title3)
                                    Text(border.label).font(.caption).lineLimit(1).minimumScaleFactor(0.7)
                                }
                                .frame(maxWidth: .infinity, minHeight: 60)
                                .foregroundStyle(selected ? Color.white : Color.primary)
                                .background(selected ? StudioDesign.accent : Color(.secondarySystemBackground),
                                            in: RoundedRectangle(cornerRadius: 12))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(border.label)
                            .accessibilityAddTraits(selected ? .isSelected : [])
                            .accessibilityIdentifier("pattern-" + border.label)
                        }
                    }
                }
            }
        }
    }
}
