import SwiftUI

struct TemplateSlot: Equatable {
    let x: Double
    let y: Double
    let width: Double
    let height: Double
    var style: PhotoBorderStyle = .scalloped
    var angle: Double = 0
    var accent: PhotoAccent?
    var accentColor: Paint?
    var borderWidth: Double?
}
enum TemplateCollection: String, CaseIterable { case decorative = "Decorative", scrapbook = "Scrapbook", clean = "Clean grids", wallpaper = "iPhone wallpaper", custom = "My templates" }
struct TemplateCaption {
    let text: String
    let x: Double
    let y: Double
    let width: Double
    var fontSize: Double = 48
    var paper: Paint?
}
struct CollageTemplate: Identifiable {
    let id: String
    let name: String
    let format: CanvasFormat
    let slots: [TemplateSlot]
    let background: Paint
    let ink: Paint
    var collection = TemplateCollection.decorative
    var captions: [TemplateCaption] = []
    var texture: PaperTexture?
    var savedLayout: Collage?
    func makeCollage(photos: [Data] = [], wallpaper: WallpaperSize? = nil) -> Collage {
        if var result = savedLayout {
            var photoIndex = 0
            for index in result.layers.indices {
                result.layers[index].id = UUID()
                if result.layers[index].isPhoto {
                    result.layers[index].photo = photoIndex < photos.count ? photos[photoIndex] : nil
                    photoIndex += 1
                }
            }
            result.convertToFreeform()
            return result
        }
        var result = Collage()
        result.templateID = id; result.format = format; result.backdrop = .color; result.primary = background; result.paperTexture = texture
        if format == .wallpaper { result.wallpaper = wallpaper ?? WallpaperSize(width: 1290, height: 2796) }
        result.layers = slots.enumerated().map { index, slot in
            var layer = CollageLayer(photo: index < photos.count ? photos[index] : nil)
            layer.templateSlot = true; layer.x = slot.x; layer.y = slot.y
            layer.width = slot.width; layer.angle = slot.angle
            layer.border = slot.borderWidth ?? min(22, slot.width * 65);
            layer.photoAccent = slot.accent; layer.accentColor = slot.accentColor; layer.borderStyle = slot.style; layer.borderColor = ink; layer.corner = 0
            var crop = PhotoCrop(); crop.fixedRatio = slot.width * result.canvasRatio / slot.height
            layer.crop = crop
            return layer
        }
        for caption in captions {
            var layer = CollageLayer()
            layer.text = caption.text; layer.x = caption.x; layer.y = caption.y; layer.width = caption.width
            layer.fontSize = caption.fontSize; layer.textColor = .ink; layer.typeface = .modern; layer.captionPaper = caption.paper
            result.layers.append(layer)
        }
        result.convertToFreeform()
        return result
    }
    static func grid(_ columns: Int, _ rows: Int, style: PhotoBorderStyle, left: Double = 0.10, top: Double = 0.10, width: Double = 0.80, height: Double = 0.80) -> [TemplateSlot] {
        let cellW = width / Double(columns), cellH = height / Double(rows)
        return (0..<rows).flatMap { row in (0..<columns).map { column in
            TemplateSlot(x: left + (Double(column)+0.5)*cellW, y: top + (Double(row)+0.5)*cellH, width: cellW*0.78, height: cellH*0.78, style: style)
        } }
    }
    static func s(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ style: PhotoBorderStyle = .scalloped, _ angle: Double = 0) -> TemplateSlot {
        TemplateSlot(x:x,y:y,width:w,height:h,style:style,angle:angle)
    }
    static let decorative: [Self] = {
        let cream = Paint(0.98,0.95,0.88), blush = Paint(0.97,0.89,0.87), sage = Paint(0.90,0.94,0.88), blue = Paint(0.89,0.93,0.97)
        let cocoa = Paint(0.36,0.24,0.19), rose = Paint(0.59,0.30,0.34), forest = Paint(0.24,0.39,0.32), navy = Paint(0.23,0.32,0.47)
        return [
            Self(id:"heirloom",name:"Heirloom",format:.portrait,slots:[s(0.5,0.5,0.68,0.70,.ornate)],background:cream,ink:cocoa),
            Self(id:"cameo",name:"Cameo Pair",format:.portrait,slots:[s(0.5,0.27,0.53,0.34,.beadedOval),s(0.5,0.73,0.53,0.34,.beadedOval)],background:blush,ink:rose),
            Self(id:"companions",name:"Companions",format:.landscape,slots:[s(0.27,0.5,0.36,0.70,.scalloped),s(0.73,0.5,0.36,0.70,.scalloped)],background:sage,ink:forest),
            Self(id:"triptych",name:"Triptych",format:.landscape,slots:grid(3,1,style:.artDeco),background:cream,ink:navy),
            Self(id:"ribbon",name:"Ribbon Story",format:.story,slots:grid(1,3,style:.looped),background:blush,ink:rose),
            Self(id:"keepsake",name:"Keepsake Four",format:.square,slots:grid(2,2,style:.scalloped),background:cream,ink:cocoa),
            Self(id:"postcards",name:"Postcards",format:.portrait,slots:grid(2,3,style:.postage),background:blue,ink:navy),
            Self(id:"salon",name:"Salon Wall",format:.portrait,slots:[s(0.27,0.25,0.30,0.26,.beadedOval),s(0.72,0.23,0.31,0.23,.ornate),s(0.5,0.52,0.38,0.23,.artDeco),s(0.26,0.79,0.29,0.23,.looped),s(0.73,0.79,0.30,0.24,.scalloped)],background:cream,ink:cocoa),
            Self(id:"focus",name:"In Focus",format:.portrait,slots:[s(0.5,0.34,0.70,0.44,.ornate),s(0.27,0.78,0.29,0.22,.scalloped),s(0.73,0.78,0.29,0.22,.scalloped)],background:blush,ink:rose),
            Self(id:"weekend",name:"Weekend Notes",format:.square,slots:[s(0.27,0.27,0.32,0.32,.postage,-6),s(0.73,0.27,0.32,0.32,.looped,5),s(0.27,0.73,0.32,0.32,.looped,4),s(0.73,0.73,0.32,0.32,.postage,-5)],background:sage,ink:forest),
            Self(id:"nine",name:"Nine Little Moments",format:.square,slots:grid(3,3,style:.scalloped),background:cream,ink:rose),
            Self(id:"dozen",name:"A Lovely Dozen",format:.portrait,slots:grid(3,4,style:.postage),background:blue,ink:navy),
            Self(id:"gallery",name:"Gallery Six",format:.landscape,slots:grid(3,2,style:.artDeco),background:cream,ink:cocoa),
            Self(id:"cascade",name:"Cascade",format:.story,slots:[s(0.35,0.19,0.44,0.22,.looped),s(0.65,0.5,0.44,0.22,.scalloped),s(0.35,0.81,0.44,0.22,.looped)],background:blush,ink:rose),
            Self(id:"centerpiece",name:"Centerpiece",format:.square,slots:[s(0.5,0.5,0.36,0.38,.beadedOval),s(0.22,0.19,0.24,0.20,.ornate),s(0.78,0.19,0.24,0.20,.ornate),s(0.22,0.81,0.24,0.20,.ornate),s(0.78,0.81,0.24,0.20,.ornate)],background:sage,ink:forest),
            Self(id:"film",name:"Sunday Film",format:.story,slots:grid(1,4,style:.postage,left:0.18,top:0.08,width:0.64,height:0.84),background:cream,ink:cocoa),
            Self(id:"botanical",name:"Botanical Eight",format:.portrait,slots:grid(2,4,style:.beadedOval),background:sage,ink:forest),
            Self(id:"horizon",name:"Horizon",format:.landscape,slots:[s(0.30,0.5,0.40,0.70,.artDeco),s(0.76,0.28,0.28,0.27,.looped),s(0.76,0.72,0.28,0.27,.looped)],background:blue,ink:navy),
            Self(id:"quilt",name:"Memory Quilt",format:.square,slots:grid(4,4,style:.scalloped,left:0.07,top:0.07,width:0.86,height:0.86),background:blush,ink:rose),
            Self(id:"celebration",name:"Celebration",format:.portrait,slots:[s(0.5,0.24,0.62,0.28,.ornate),s(0.25,0.55,0.28,0.20,.looped),s(0.75,0.55,0.28,0.20,.looped),s(0.20,0.82,0.20,0.16,.beadedOval),s(0.50,0.82,0.20,0.16,.beadedOval),s(0.80,0.82,0.20,0.16,.beadedOval)],background:cream,ink:forest)
        ]
    }()
    static let all: [Self] = decorative + scrapbook + photoPiles + cleanGrids + wallpapers
}

struct TemplateGallery: View {
    let apply: (CollageTemplate, WallpaperSize) -> Void
    var customTemplates: [SavedTemplate] = []
    var deleteCustom: (String) -> Void = { _ in }
    @State private var deleting: CollageTemplate?
    private var templates: [CollageTemplate] { CollageTemplate.all + customTemplates.map(\.template) }
    @State private var pending: CollageTemplate?
    @State private var collection: TemplateCollection?
    let hasContent: Bool
    /// Size used for iPhone wallpaper templates, both in previews and when applied.
    var wallpaper: WallpaperSize = .thisDevice
    private var wallpaperSize: WallpaperSize { wallpaper }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("\(templates.count) layouts, ready for your memories").font(.title2.weight(.semibold))
                Text("Choose a layout, then fill its frames with Photos. Move, resize, recolor, and crop every frame to make it yours. Original templates stay unchanged.").font(.subheadline).foregroundStyle(.secondary)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        collectionButton("All", value: nil)
                        ForEach(TemplateCollection.allCases, id: \.self) { item in collectionButton(item.rawValue, value: item) }
                    }
                }
                if collection == .wallpaper {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Made for your lock screen").font(.headline)
                        Text("Photos sit below the clock area. These layouts use \(wallpaperSize.width) × \(wallpaperSize.height) pixels; change the size later in the Background panel.").font(.caption).foregroundStyle(.secondary)
                    }.padding().background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
                }
                if collection == .custom && customTemplates.isEmpty {
                    ContentUnavailableView("Your layouts belong here", systemImage: "square.grid.2x2", description: Text("Arrange photos on your canvas, then tap Save layout as template above."))
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 145), spacing: 18)], spacing: 22) {
                    ForEach(templates.filter { collection == nil || $0.collection == collection }) { template in
                        Button {
                            if hasContent { pending = template } else { apply(template, wallpaperSize) }
                        } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                CanvasView(collage: .constant(TemplatePreviews.collage(for: template, wallpaper: wallpaperSize)), selected: .constant(nil), editing: false)
                                    .frame(height: 175).frame(maxWidth: .infinity).background(Color(.secondarySystemBackground))
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                Text(template.name).font(.subheadline.weight(.semibold)).foregroundStyle(.primary)
                                Text("\(template.slots.count) \(template.slots.count == 1 ? "photo" : "photos") · \(template.format.rawValue)").font(.caption).foregroundStyle(.secondary)
                            }
                        }.buttonStyle(.plain).accessibilityIdentifier("template-" + template.id)
                        .contextMenu {
                            if template.collection == .custom { Button("Delete template", role: .destructive) { deleting = template } }
                        }
                    }
                }
            }.padding(20)
        }
        .confirmationDialog("Delete saved template?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }), titleVisibility: .visible) {
            Button("Delete template", role: .destructive) { if let deleting { deleteCustom(deleting.id) }; deleting = nil }
        } message: { Text("Your current collage will stay unchanged.") }
        .confirmationDialog("Use \(pending?.name ?? "this template")?", isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }), titleVisibility: .visible) {
            Button("Use template") { if let pending { apply(pending, wallpaperSize) }; pending = nil }
        } message: {
            Text("This replaces the current layout, text, and canvas shape. Up to \(pending?.slots.count ?? 0) existing photos will fill the new frames; any extra photos will be left out. You can Undo this.")
        }
    }
    private func collectionButton(_ title: String, value: TemplateCollection?) -> some View {
        Button { collection = value } label: {
            Text(title).font(.subheadline.weight(.medium)).padding(.horizontal, 15).padding(.vertical, 9)
                .background(collection == value ? Color.accentColor : Color(.secondarySystemBackground), in: Capsule())
                .foregroundStyle(collection == value ? .white : .primary)
        }.accessibilityIdentifier("collection-" + title)
    }

}

/// Gallery previews are built once per template and size instead of on every redraw.
@MainActor enum TemplatePreviews {
    private static var cache: [String: Collage] = [:]
    static func collage(for template: CollageTemplate, wallpaper: WallpaperSize) -> Collage {
        let key = "\(template.id)-\(wallpaper.width)x\(wallpaper.height)"
        if let cached = cache[key] { return cached }
        let collage = template.makeCollage(wallpaper: wallpaper)
        cache[key] = collage
        return collage
    }
}

extension CollageTemplate {
    static let wallpapers: [Self] = {
        let sage = Paint(0.86, 0.91, 0.84), blue = Paint(0.84, 0.90, 0.96)
        let layouts: [(String, String, [TemplateSlot], Paint)] = [
            ("wallpaper-focus", "Quiet Focus", [s(0.5,0.61,0.72,0.43,.instant)], .cream),
            ("wallpaper-pair", "Daily Favorites", [s(0.35,0.46,0.46,0.23,.instant,-6),s(0.64,0.73,0.46,0.23,.instant,5)], sage),
            ("wallpaper-film", "Pocket Film", grid(1,3,style:.postage,left:0.20,top:0.32,width:0.60,height:0.57), blue),
            ("wallpaper-four", "Four Happy Things", grid(2,2,style:.scalloped,left:0.08,top:0.34,width:0.84,height:0.53), .cream),
            ("wallpaper-six", "Everyday Gallery", grid(2,3,style:.solid,left:0.07,top:0.31,width:0.86,height:0.59), sage),
            ("wallpaper-cameo", "Little Heirloom", [s(0.5,0.60,0.65,0.43,.beadedOval)], Paint(0.97,0.89,0.87)),
            ("wallpaper-tape", "Pinned to My Day", [TemplateSlot(x:0.38,y:0.46,width:0.48,height:0.24,style:.instant,angle:-7,accent:.tape),TemplateSlot(x:0.62,y:0.73,width:0.48,height:0.24,style:.tornPaper,angle:5,accent:.pin)], .cream),
            ("wallpaper-grid", "Nine Memories", grid(3,3,style:.solid,left:0.05,top:0.34,width:0.90,height:0.53), blue)
        ]
        return layouts.map { Self(id:$0.0,name:$0.1,format:.wallpaper,slots:$0.2,background:$0.3,ink:.white,collection:.wallpaper) }
    }()
}
