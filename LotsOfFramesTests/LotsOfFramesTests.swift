import XCTest
import SwiftUI
@testable import LotsOfFrames

final class LotsOfFramesTests: XCTestCase {
    func testProjectRoundTripAndTemplateIndependence() throws {
        let template = CollageTemplate.all[0]
        let original = template.makeCollage()
        var edited = original
        edited.layers[0].x = 0.1
        edited.layers[0].resize(by: 1.2)
        XCTAssertEqual(template.makeCollage().layers[0].x, original.layers[0].x)
        XCTAssertEqual(template.makeCollage().layers[0].width, original.layers[0].width)
        let project = CollageProject(name: "Regression project", collage: edited)
        defer { try? project.delete() }
        try project.save()
        let restored = try CollageProject.load(from: project.url)
        XCTAssertEqual(restored.id, project.id)
        XCTAssertEqual(restored.name, project.name)
        XCTAssertEqual(restored.collage, edited)
    }
    @MainActor func testFocusedPreviewIsOnlyAVisualTreatment() throws {
        var collage = Collage()
        let photo = UIGraphicsImageRenderer(size: CGSize(width: 100, height: 100)).image { context in
            UIColor.red.setFill(); context.fill(CGRect(x: 0, y: 0, width: 100, height: 100))
        }
        let id = try XCTUnwrap(collage.addPhoto(try XCTUnwrap(photo.pngData())))
        let original = collage
        func render(focus: UUID?) throws -> Data {
            let renderer = ImageRenderer(content: CanvasView(collage: .constant(collage), selected: .constant(nil), editing: false, focusedLayer: focus).frame(width: 200, height: 250))
            return try XCTUnwrap(renderer.uiImage?.pngData())
        }
        let normal = try render(focus: nil)
        XCTAssertNotEqual(normal, try render(focus: id))
        XCTAssertEqual(normal, try render(focus: nil))
        XCTAssertEqual(collage, original)
    }
    func testResizeAllowsTemplateFramesAndScalesText() {
        var text = CollageLayer()
        text.resize(by: 1.5)
        XCTAssertEqual(text.width, 0.72, accuracy: 0.0001)
        XCTAssertEqual(text.fontSize, 96)
        text.resize(by: 100)
        XCTAssertEqual(text.width, 1.5)
        var locked = CollageLayer()
        locked.templateSlot = true
        let original = locked
        locked.resize(by: 2)
        XCTAssertEqual(locked.width, original.width * 2)
    }
    @MainActor func testUndoRedoRestoresObjectsAndPreservesCanvasSettings() {
        let studio = Studio()
        let original = studio.collage
        var changed = original
        changed.layers.append(CollageObject.heart.layer())
        changed.primary = .ink
        studio.collage = changed
        studio.undo()
        XCTAssertEqual(studio.collage.layers, original.layers)
        XCTAssertEqual(studio.collage.primary, .ink)
        let undoCount = studio.undoHistory.count
        let redoCount = studio.redoHistory.count
        studio.collage.primary = .peach
        XCTAssertEqual(studio.undoHistory.count, undoCount)
        XCTAssertEqual(studio.redoHistory.count, redoCount)
        changed.primary = .peach
        studio.redo()
        XCTAssertEqual(studio.collage, changed)
        studio.selected = changed.layers.last?.id
        studio.deleteSelected()
        studio.undo()
        XCTAssertEqual(studio.collage, changed)
    }
    func testSavedTemplatePreservesLayoutWithoutReusingPhotos() throws {
        var collage = Collage()
        let image = UIGraphicsImageRenderer(size: CGSize(width: 600, height: 400)).image { _ in UIColor.red.setFill(); UIRectFill(CGRect(x: 0,y: 0,width: 600,height: 400)) }
        _ = collage.addPhoto(try XCTUnwrap(image.pngData()))
        collage.layers[0].angle = 17
        collage.layers[0].photoAccent = .clip
        collage.layers[0].accentColor = .peach
        collage.layers[0].crop = PhotoCrop(shape: .square, zoom: 3, x: 0.7)
        var caption = CollageLayer(); caption.text = "Summer"; collage.layers.append(caption)
        let saved = SavedTemplate(name: "Favorites", collage: collage)
        let decoded = try JSONDecoder().decode(SavedTemplate.self, from: JSONEncoder().encode(saved))
        let empty = decoded.template.makeCollage()
        XCTAssertEqual(empty.emptySlots, 1)
        XCTAssertNil(empty.layers[0].photo)
        XCTAssertEqual(empty.layers[0].angle, 17)
        XCTAssertEqual(empty.layers[0].photoAccent, .clip)
        XCTAssertEqual(empty.layers[0].accentColor, .peach)
        XCTAssertEqual(empty.layers[0].crop?.fixedRatio, 1)
        XCTAssertEqual(empty.layers[0].crop?.zoom, 1)
        XCTAssertEqual(empty.layers[1].text, "Summer")
        XCTAssertNotEqual(empty.layers[0].id, collage.layers[0].id)
        let filled = decoded.template.makeCollage(photos: [Data([8])])
        XCTAssertEqual(filled.photoCount, 1)
        XCTAssertEqual(filled.emptySlots, 0)
        XCTAssertEqual(filled.layers[0].photo, Data([8]))
        XCTAssertEqual(collage.layers[0].crop?.zoom, 3)
    }
    func testWallpaperTemplatesAdaptToScreenAndKeepNormalizedFrames() {
        for template in CollageTemplate.wallpapers {
            var collage = template.makeCollage(wallpaper: WallpaperSize(width: 1170, height: 2532))
            XCTAssertEqual(collage.exportSize, CGSize(width: 1170, height: 2532))
            let originalRatios = collage.layers.map { $0.crop?.fixedRatio }
            collage.resizeWallpaper(to: WallpaperSize(width: 1320, height: 2868))
            XCTAssertEqual(collage.exportSize, CGSize(width: 1320, height: 2868))
            for (layer, slot) in zip(collage.layers, template.slots) {
                XCTAssertTrue(originalRatios.contains(layer.crop?.fixedRatio))
                XCTAssertGreaterThan(slot.y - slot.height / 2, 0.30)
            }
        }
    }
    @MainActor func testBlankSlateKeepsDimensionsAndSavedTemplates() {
        let studio = Studio()
        studio.collage = CollageTemplate.wallpapers[0].makeCollage(wallpaper: WallpaperSize(width: 1320, height: 2868))
        studio.customTemplates = [SavedTemplate(name: "Keep me", collage: studio.collage)]
        studio.selected = studio.collage.layers.first?.id
        studio.collage.layers.append(CollageLayer())
        studio.collage.backgroundPhoto = Data([1])
        studio.resetCanvas()
        XCTAssertTrue(studio.collage.layers.isEmpty)
        XCTAssertNil(studio.selected)
        XCTAssertNil(studio.collage.templateID)
        XCTAssertNil(studio.collage.backgroundPhoto)
        XCTAssertNil(studio.collage.paperTexture)
        XCTAssertEqual(studio.collage.backdrop, .color)
        XCTAssertEqual(studio.collage.primary, .white)
        XCTAssertEqual(studio.collage.exportSize, CGSize(width: 1320, height: 2868))
        XCTAssertEqual(studio.customTemplates.count, 1)
    }
    @MainActor func testConversionPreservesEveryLayerAndRenderedAppearance() throws {
        let image = UIGraphicsImageRenderer(size: CGSize(width: 40, height: 60)).image { context in
            UIColor.systemTeal.setFill(); context.fill(CGRect(x: 0, y: 0, width: 40, height: 60))
        }
        let photo = try XCTUnwrap(image.pngData())
        for template in CollageTemplate.all {
            var collage = template.makeCollage(photos: Array(repeating: photo, count: max(1, template.slots.count - 1)))
            let original = collage
            let before = ImageRenderer(content: CanvasView(collage: .constant(collage), selected: .constant(nil), editing: false).frame(width: 300, height: 300 / collage.canvasRatio))
            let beforeData = try XCTUnwrap(before.uiImage?.pngData())
            collage.convertToFreeform()
            XCTAssertEqual(collage.layers.count, original.layers.count, template.name)
            XCTAssertEqual(collage.photoCount, original.photoCount, template.name)
            XCTAssertEqual(collage.emptySlots, original.emptySlots, template.name)
            XCTAssertNil(collage.templateID)
            for (layer, old) in zip(collage.layers, original.layers) {
                var expected = old
                if expected.isPhoto { expected.photoPlaceholder = true }
                expected.templateSlot = nil
                XCTAssertEqual(layer, expected, template.name)
            }
            let after = ImageRenderer(content: CanvasView(collage: .constant(collage), selected: .constant(nil), editing: false).frame(width: 300, height: 300 / collage.canvasRatio))
            XCTAssertEqual(beforeData, try XCTUnwrap(after.uiImage?.pngData()), template.name)
            let restored = try JSONDecoder().decode(Collage.self, from: JSONEncoder().encode(collage))
            XCTAssertEqual(restored, collage)
            if collage.emptySlots > 0 {
                let count = collage.layers.count
                XCTAssertNotNil(collage.addPhoto(photo))
                XCTAssertEqual(collage.layers.count, count)
            }
        }
    }
    @MainActor func testObjectsRenderPersistAndSurviveTemplates() throws {
        var collage = CollageTemplate.all[0].makeCollage()
        for object in CollageObject.allCases {
            var layer = object.layer()
            layer.objectOpacity = 0.7; layer.angle = 24; layer.textColor = .ink
            collage.layers.append(layer)
            let renderer = ImageRenderer(content: CollageObjectView(layer: layer, width: 80))
            XCTAssertNotNil(renderer.uiImage, object.rawValue)
            if object != .emoji && object != .note && object != .tape {
                XCTAssertNotNil(UIImage(systemName: object.symbol), object.rawValue)
            }
        }
        let restored = try JSONDecoder().decode(Collage.self, from: JSONEncoder().encode(collage))
        XCTAssertEqual(restored, collage)
        let saved = SavedTemplate(name: "Decorated", collage: collage)
        var reused = saved.template.makeCollage()
        reused.convertToFreeform()
        XCTAssertEqual(reused.layers.compactMap(\.object), CollageObject.allCases)
        XCTAssertEqual(reused.layers.filter { $0.object != nil }.map(\.textColor), Array(repeating: Paint.ink, count: CollageObject.allCases.count))
    }
    @MainActor func testTextileFramePreview() throws {
        let view = HStack(spacing: 30) {
            ForEach([PhotoBorderStyle.woven, .braided], id: \.self) { style in
                VStack {
                    Color(red: 0.88, green: 0.92, blue: 0.87).frame(width: 210, height: 260).padding(36)
                        .background { DecorativeFrame(style: style, color: Color(red: 0.68, green: 0.40, blue: 0.22), thickness: 36) }
                    Text(style.rawValue).foregroundStyle(.black)
                }
            }
        }.padding(24).background(.white)
        let renderer = ImageRenderer(content: view); renderer.scale = 2
        let attachment = XCTAttachment(image: try XCTUnwrap(renderer.uiImage))
        attachment.name = "Woven and braided frames"; attachment.lifetime = .keepAlways; add(attachment)
    }
    @MainActor func testPhotoPileCatalogue() throws {
        let view = VStack(spacing: 18) {
            ForEach(0..<5) { row in
                HStack(spacing: 18) {
                    ForEach(0..<2) { column in
                        let template = CollageTemplate.photoPiles[row*2+column]
                        VStack {
                            CanvasView(collage: .constant(template.makeCollage()), selected: .constant(nil), editing: false)
                                .frame(width: 230, height: 250)
                            Text(template.name).foregroundStyle(.black).font(.system(size: 15))
                        }
                    }
                }
            }
        }.padding(24).background(.white)
        let renderer = ImageRenderer(content: view); renderer.scale = 2
        let attachment = XCTAttachment(image: try XCTUnwrap(renderer.uiImage))
        attachment.name = "Photo pile templates"; attachment.lifetime = .keepAlways; add(attachment)
    }
    @MainActor func testHomeGuidePersistsButNeverExports() throws {
        var collage = CollageTemplate.all[0].makeCollage()
        let original = collage.layers
        let screenshot = UIGraphicsImageRenderer(size:CGSize(width:100,height:200)).image { context in
            UIColor.red.setFill(); context.fill(CGRect(x:0,y:0,width:100,height:200))
        }
        let guide = HomeScreenGuide(screenshot:try XCTUnwrap(screenshot.pngData()),size:WallpaperSize(width:1170,height:2532))
        collage.applyHomeGuide(guide)
        XCTAssertEqual(collage.layers.map(\.id),original.map(\.id))
        XCTAssertEqual(collage.exportSize,CGSize(width:1170,height:2532))
        XCTAssertEqual(try JSONDecoder().decode(Collage.self,from:JSONEncoder().encode(collage)),collage)
        func render(_ value: Collage) -> Data? {
            ImageRenderer(content:CanvasView(collage:.constant(value),selected:.constant(nil),editing:false).frame(width:200,height:400)).uiImage?.pngData()
        }
        let withGuide = try XCTUnwrap(render(collage))
        XCTAssertNil(SavedTemplate(name:"Layout",collage:collage).layout.homeScreenGuide)
        collage.homeScreenGuide = nil
        XCTAssertEqual(withGuide,try XCTUnwrap(render(collage)))
    }
    @MainActor func testScreenshotToggleRestoresBackgroundAndKeepsLayers() throws {
        var collage = Collage()
        collage.layers = [CollageObject.heart.layer()]
        let original = collage
        let image = UIGraphicsImageRenderer(size:CGSize(width:100,height:200)).image { context in
            UIColor.blue.setFill(); context.fill(CGRect(x:0,y:0,width:100,height:200))
        }
        func render(_ value: Collage) -> Data? {
            ImageRenderer(content:CanvasView(collage:.constant(value),selected:.constant(nil),editing:true).frame(width:200,height:250)).uiImage?.pngData()
        }
        let background = try XCTUnwrap(render(collage))
        collage.homeScreenGuide = HomeScreenGuide(screenshot:try XCTUnwrap(image.pngData()),size:WallpaperSize(width:100,height:200))
        XCTAssertNotEqual(background,try XCTUnwrap(render(collage)))
        collage.homeScreenGuide?.visible = false
        XCTAssertEqual(background,try XCTUnwrap(render(collage)))
        XCTAssertEqual(collage.layers,original.layers)
        XCTAssertEqual(collage.format,original.format)
        XCTAssertEqual(collage.primary,original.primary)
        XCTAssertEqual(collage.secondary,original.secondary)
        XCTAssertEqual(collage.backdrop,original.backdrop)
    }
    func testFreeformHasNoSixPhotoLimit() throws {
        var collage = Collage()
        collage.backgroundPhoto = Data([1])
        collage.layers.append(CollageLayer())
        for _ in 0..<30 { XCTAssertNotNil(collage.addPhoto(Data([2]))) }
        XCTAssertEqual(collage.photoCount, 30)
        XCTAssertEqual(collage.layers.count, 31)
        XCTAssertTrue(collage.layers.allSatisfy { (0...1).contains($0.x) && (0...1).contains($0.y) })
    }
    func testDraftRoundTripPreservesStylesAndLayerOrder() throws {
        var collage = Collage()
        collage.format = .story
        collage.backdrop = .photo
        collage.backgroundPhoto = Data([1, 2])
        _ = collage.addPhoto(Data([3, 4]))
        var text = CollageLayer()
        text.text = "Our weekend"; text.fontSize = 92; text.bold = true; text.angle = -15
        text.typeface = .rounded; text.x = 0.2
        collage.layers.append(text)
        let restored = try JSONDecoder().decode(Collage.self, from: JSONEncoder().encode(collage))
        XCTAssertEqual(restored, collage)
    }
    func testGestureBoundsKeepLayersRecoverable() {
        var layer = CollageLayer()
        layer.x = -5; layer.y = 8; layer.width = 0
        layer.constrain()
        XCTAssertEqual(layer.x, 0); XCTAssertEqual(layer.y, 1); XCTAssertEqual(layer.width, 0.12)
        layer.width = 10; layer.constrain(); XCTAssertEqual(layer.width, 1.5)
    }
    @MainActor func testLayerOrderingAndDeletion() {
        let studio = Studio()
        let first = CollageLayer(), second = CollageLayer()
        studio.collage.layers = [first, second]; studio.selected = first.id
        studio.moveSelected(toFront: true)
        XCTAssertEqual(studio.collage.layers.last?.id, first.id)
        studio.moveSelected(toFront: false)
        XCTAssertEqual(studio.collage.layers.first?.id, first.id)
        studio.deleteSelected()
        XCTAssertEqual(studio.collage.layers.map(\.id), [second.id]); XCTAssertNil(studio.selected)
    }
    @MainActor func testExportRendersPhotoAndCanvasAtRequestedSize() throws {
        let photo = UIGraphicsImageRenderer(size: CGSize(width: 100, height: 100)).image { context in
            UIColor.red.setFill(); context.fill(CGRect(x: 0, y: 0, width: 100, height: 100))
        }
        var collage = Collage()
        collage.format = .square; collage.backdrop = .color; collage.primary = .white
        _ = collage.addPhoto(try XCTUnwrap(photo.pngData()))
        let renderer = ImageRenderer(content: CanvasView(collage: .constant(collage), selected: .constant(nil), editing: false).frame(width: 400, height: 400))
        renderer.scale = 1
        let output = try XCTUnwrap(renderer.uiImage)
        XCTAssertEqual(output.size, CGSize(width: 400, height: 400))
        let cg = try XCTUnwrap(output.cgImage)
        var pixel = [UInt8](repeating: 0, count: 4)
        let context = try XCTUnwrap(CGContext(data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.draw(cg, in: CGRect(x: -200, y: -200, width: 400, height: 400))
        XCTAssertGreaterThan(pixel[0], 240)
        XCTAssertLessThan(pixel[1], 20)
        XCTAssertLessThan(pixel[2], 20)
    }

    func testExistingDraftStillDecodesWithoutNewFields() throws {
        var original = Collage()
        original.layers = [CollageLayer()]
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(original)) as? [String: Any])
        json.removeValue(forKey: "wallpaper")
        var layers = try XCTUnwrap(json["layers"] as? [[String: Any]])
        layers[0].removeValue(forKey: "crop"); json["layers"] = layers
        let restored = try JSONDecoder().decode(Collage.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertNil(restored.wallpaper); XCTAssertNil(restored.layers[0].crop)
        XCTAssertEqual(restored, original)
    }
    func testWallpaperDimensionsAndCropPersist() throws {
        var collage = Collage()
        collage.format = .wallpaper
        collage.wallpaper = WallpaperSize(width: 1320, height: 2868)
        var photo = CollageLayer(photo: Data([1]))
        photo.crop = PhotoCrop(shape: .square, zoom: 2.5, x: -0.6, y: 0.4)
        collage.layers = [photo]
        let restored = try JSONDecoder().decode(Collage.self, from: JSONEncoder().encode(collage))
        XCTAssertEqual(restored, collage)
        XCTAssertEqual(restored.exportSize, CGSize(width: 1320, height: 2868))
        XCTAssertEqual(restored.canvasRatio, 1320.0 / 2868.0, accuracy: 0.000001)
    }
    func testCropCannotExposeEmptySpaceAtAnyEdge() {
        for shape in CropShape.allCases {
            for zoom in [1.0, 2.0, 5.0] {
                for edge in [-1.0, 0.0, 1.0] {
                    let crop = PhotoCrop(shape: shape, zoom: zoom, x: edge, y: edge)
                    let g = crop.geometry(image: CGSize(width: 800, height: 1200), width: 240)
                    XCTAssertGreaterThanOrEqual(g.image.width + 0.001, g.frame.width + 2 * abs(g.offset.width))
                    XCTAssertGreaterThanOrEqual(g.image.height + 0.001, g.frame.height + 2 * abs(g.offset.height))
                }
            }
        }
    }
    @MainActor func testCroppedPhotoExportsSelectedRegion() throws {
        let source = UIGraphicsImageRenderer(size: CGSize(width: 200, height: 100)).image { c in
            UIColor.red.setFill(); c.fill(CGRect(x: 0, y: 0, width: 100, height: 100))
            UIColor.blue.setFill(); c.fill(CGRect(x: 100, y: 0, width: 100, height: 100))
        }
        let renderer = ImageRenderer(content: CroppedPhoto(image: source, crop: PhotoCrop(shape: .square, zoom: 1, x: -1, y: 0), width: 100))
        renderer.scale = 1
        let cg = try XCTUnwrap(renderer.uiImage?.cgImage)
        XCTAssertEqual(cg.width, 100); XCTAssertEqual(cg.height, 100)
        var pixel = [UInt8](repeating: 0, count: 4)
        let context = try XCTUnwrap(CGContext(data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.draw(cg, in: CGRect(x: -50, y: -50, width: 100, height: 100))
        XCTAssertLessThan(pixel[0], 20); XCTAssertGreaterThan(pixel[2], 240)
    }

    @MainActor func testBorderStylesRenderDistinctlyAndPersist() throws {
        let photo = UIGraphicsImageRenderer(size: CGSize(width: 100, height: 100)).image { c in
            UIColor.red.setFill(); c.fill(CGRect(x: 0, y: 0, width: 100, height: 100))
        }
        var outputs = Set<Data>()
        for style in PhotoBorderStyle.allCases {
            var layer = CollageLayer(photo: photo.pngData())
            layer.borderStyle = style; layer.border = 12
            let decoded = try JSONDecoder().decode(CollageLayer.self, from: JSONEncoder().encode(layer))
            XCTAssertEqual(decoded.borderStyle, style)
            let renderer = ImageRenderer(content: FramedPhoto(image: photo, layer: layer, width: 100, unit: 1))
            renderer.scale = 1
            outputs.insert(try XCTUnwrap(renderer.uiImage?.pngData()))
        }
        XCTAssertEqual(outputs.count, PhotoBorderStyle.allCases.count)
        var legacy = CollageLayer(photo: photo.pngData())
        XCTAssertNil(legacy.borderStyle)
        let old = ImageRenderer(content: FramedPhoto(image: photo, layer: legacy, width: 100, unit: 1))
        legacy.borderStyle = .solid
        let solid = ImageRenderer(content: FramedPhoto(image: photo, layer: legacy, width: 100, unit: 1))
        XCTAssertEqual(old.uiImage?.pngData(), solid.uiImage?.pngData())
    }

    func testAllTemplatesHaveUniqueLayoutsAndSafeFrames() throws {
        XCTAssertEqual(CollageTemplate.all.count, 53)
        XCTAssertEqual(Set(CollageTemplate.all.map(\.id)).count, 53)
        var layouts = Set<String>()
        for template in CollageTemplate.all {
            let collage = template.makeCollage()
            XCTAssertEqual(collage.emptySlots, template.slots.count)
            XCTAssertEqual(collage.photoCount, 0)
            XCTAssertTrue(collage.layers.filter(\.isPhoto).allSatisfy(\.isPhoto))
            XCTAssertEqual(collage.layers.filter { !$0.isPhoto }.count, template.captions.count)
            layouts.insert(template.slots.map { "\($0.x),\($0.y),\($0.width),\($0.height),\($0.angle)" }.joined(separator: ";"))
            for (layer, slot) in zip(collage.layers, template.slots) {
                XCTAssertEqual(layer.crop?.fixedRatio, slot.width * collage.canvasRatio / slot.height)
                let angle = abs(slot.angle) * .pi / 180
                let w = slot.width + 2 * layer.border / 1000
                let h = slot.height + 2 * layer.border / 1000 * collage.canvasRatio
                let halfW = (w * cos(angle) + h / collage.canvasRatio * sin(angle)) / 2
                let halfH = (h * cos(angle) + w * collage.canvasRatio * sin(angle)) / 2
                XCTAssertGreaterThanOrEqual(slot.x - halfW, 0, template.name)
                XCTAssertLessThanOrEqual(slot.x + halfW, 1, template.name)
                XCTAssertGreaterThanOrEqual(slot.y - halfH, 0, template.name)
                XCTAssertLessThanOrEqual(slot.y + halfH, 1, template.name)
            }
            let decoded = try JSONDecoder().decode(Collage.self, from: JSONEncoder().encode(collage))
            XCTAssertEqual(decoded, collage)
        }
        XCTAssertEqual(layouts.count, 53)
    }
    @MainActor func testTemplateFramesAllowExtraPhotosReorderingAndDeletion() throws {
        let studio = Studio()
        studio.collage = try XCTUnwrap(CollageTemplate.all.first { $0.id == "quilt" }).makeCollage()
        let initial = studio.collage.layers
        for _ in 0..<16 { XCTAssertNotNil(studio.collage.addPhoto(Data([1]))) }
        XCTAssertEqual(studio.collage.photoCount, 16)
        XCTAssertNotNil(studio.collage.addPhoto(Data([2])))
        studio.selected = initial[3].id
        studio.moveSelected(toFront: true)
        XCTAssertEqual(studio.collage.layers.last?.id, initial[3].id)
        studio.deleteSelected()
        XCTAssertFalse(studio.collage.layers.contains { $0.id == initial[3].id })
        XCTAssertEqual(studio.collage.layers.count, 16)
        let template = try XCTUnwrap(CollageTemplate.all.first { $0.id == "quilt" })
        XCTAssertEqual(template.makeCollage().layers[3].x, initial[3].x)
    }
    @MainActor func testDecorativeFramesRecolorAndRenderCatalogue() throws {
        for style in PhotoBorderStyle.decorativeFrames {
            let red = ImageRenderer(content: DecorativeFrame(style: style, color: .red, thickness: 20).frame(width: 180, height: 150))
            let blue = ImageRenderer(content: DecorativeFrame(style: style, color: .blue, thickness: 20).frame(width: 180, height: 150))
            XCTAssertNotEqual(try XCTUnwrap(red.uiImage?.pngData()), try XCTUnwrap(blue.uiImage?.pngData()), style.rawValue)
        }
        let view = VStack(spacing: 18) {
            ForEach(0..<7) { row in
                HStack(alignment: .top, spacing: 18) {
                    ForEach(0..<5) { column in
                        let template = CollageTemplate.all[row * 5 + column]
                        VStack(spacing: 6) {
                            CanvasView(collage: .constant(template.makeCollage()), selected: .constant(nil), editing: false)
                                .frame(width: 180, height: 220)
                            Text(template.name).font(.system(size: 13)).foregroundStyle(.black)
                        }
                    }
                }
            }
        }.padding(24).background(.white)
        let renderer = ImageRenderer(content: view); renderer.scale = 1
        let attachment = XCTAttachment(image: try XCTUnwrap(renderer.uiImage))
        attachment.name = "Thirty-five template designs"; attachment.lifetime = .keepAlways; add(attachment)
    }

    func testScrapbookAccentsAndEditableCaptionsPersist() throws {
        XCTAssertEqual(CollageTemplate.scrapbook.count, 6)
        XCTAssertEqual(CollageTemplate.cleanGrids.count, 9)
        let scrapbook = CollageTemplate.scrapbook[0].makeCollage()
        XCTAssertTrue(scrapbook.layers.allSatisfy { $0.photoAccent == .tape })
        XCTAssertEqual(scrapbook.paperTexture, .kraft)
        var clean = CollageTemplate.cleanGrids[0].makeCollage()
        let captionIndex = try XCTUnwrap(clean.layers.firstIndex { !$0.isPhoto })
        clean.layers[captionIndex].text = "Our holiday"
        clean.layers[captionIndex].captionPaper = .peach
        let decoded = try JSONDecoder().decode(Collage.self, from: JSONEncoder().encode(clean))
        XCTAssertEqual(decoded, clean)
        XCTAssertEqual(decoded.emptySlots, 4)
    }

    func testPhotosAreStoredBesideProjectAndRestored() throws {
        var collage = Collage()
        _ = collage.addPhoto(Data([1, 2, 3]))
        _ = collage.addPhoto(Data([4, 5, 6]))
        collage.backgroundPhoto = Data([7, 8])
        collage.homeScreenGuide = HomeScreenGuide(screenshot: Data([9]), size: WallpaperSize())
        var project = CollageProject(name: "Files", collage: collage)
        defer { try? project.delete() }
        try project.save()
        let json = try String(decoding: Data(contentsOf: project.url), as: UTF8.self)
        XCTAssertFalse(json.contains(Data([1, 2, 3]).base64EncodedString()))
        XCTAssertEqual(try CollageProject.load(from: project.url).collage, collage)
        let listed = try CollageProject.load(from: project.url, photos: false)
        XCTAssertNil(listed.collage.layers[0].photo)
        XCTAssertTrue(listed.collage.layers.allSatisfy(\.isPhoto))
        // Saving a listed (photo-less) project, as rename does, keeps its photos.
        var renamed = listed; renamed.name = "Renamed"
        try renamed.save()
        XCTAssertEqual(try CollageProject.load(from: project.url).collage, collage)
        // Removed photos are cleaned up.
        project.collage.layers.removeLast()
        try project.save()
        let files = try FileManager.default.contentsOfDirectory(atPath: project.assetsDirectory.path).filter { $0.hasSuffix(".img") }
        XCTAssertEqual(files.count, 3)
    }
    @MainActor func testTemplateAndBlankSlateUndoRestoreTheWholeCanvas() {
        let studio = Studio()
        var start = Collage(); start.primary = .peach; start.backdrop = .color
        _ = start.addPhoto(Data([1]))
        studio.collage = start
        let before = studio.collage
        let template = CollageTemplate.decorative.first { $0.format == .landscape }!
        studio.replaceCanvas { $0 = template.makeCollage(photos: [Data([1])]) }
        XCTAssertEqual(studio.collage.format, .landscape)
        studio.undo()
        XCTAssertEqual(studio.collage, before)
        studio.redo()
        XCTAssertEqual(studio.collage.format, .landscape)
        studio.undo()
        studio.resetCanvas()
        XCTAssertEqual(studio.collage.primary, .white)
        studio.undo()
        XCTAssertEqual(studio.collage, before)
    }
    func testCanvasChangesKeepFramesInPlaceAndExportCanSkipEmptyFrames() {
        var collage = CollageTemplate.decorative[0].makeCollage()
        let slot = collage.layers[0]
        collage.changeCanvas(to: .square)
        XCTAssertEqual(collage.layers[0].x, slot.x)
        XCTAssertEqual(collage.layers[0].crop!.fixedRatio!, slot.crop!.fixedRatio! * (1 / CanvasFormat.portrait.ratio), accuracy: 0.0001)
        collage.changeCanvas(to: .wallpaper, wallpaper: WallpaperSize(width: 100, height: 99999))
        XCTAssertEqual(collage.exportSize, CGSize(width: 320, height: 6000))
        XCTAssertEqual(collage.withoutEmptyFrames.emptySlots, 0)
        XCTAssertEqual(collage.emptySlots, 1)
    }
    func testSavedTemplatesDropBackgroundPhotos() {
        var collage = Collage(); collage.backdrop = .photo; collage.backgroundPhoto = Data([1])
        _ = collage.addPhoto(Data([2]))
        let saved = SavedTemplate(name: "No photos", collage: collage)
        XCTAssertNil(saved.layout.backgroundPhoto)
        XCTAssertEqual(saved.layout.backdrop, .color)
    }
    func testMissingProjectAssetsDoNotSilentlyBecomeEmptyPhotos() throws {
        for asset in 0..<3 {
            var collage = Collage()
            _ = collage.addPhoto(Data([1]))
            collage.backgroundPhoto = Data([2])
            collage.homeScreenGuide = HomeScreenGuide(screenshot: Data([3]), size: WallpaperSize())
            let project = CollageProject(name: "Missing asset", collage: collage)
            defer { try? project.delete() }
            try project.save()
            let metadata = try CollageProject.load(from: project.url, photos: false)
            let names = [metadata.collage.layers[0].photoFile, metadata.collage.backgroundPhotoFile,
                         metadata.collage.homeScreenGuide?.screenshotFile]
            let original = try Data(contentsOf: project.url)
            try FileManager.default.removeItem(at: project.assetsDirectory.appending(path: try XCTUnwrap(names[asset])))
            XCTAssertThrowsError(try CollageProject.load(from: project.url))
            XCTAssertEqual(try Data(contentsOf: project.url), original)
            XCTAssertNoThrow(try CollageProject.load(from: project.url, photos: false))
        }
    }
    @MainActor func testSaveFailureKeepsEditsAvailableForRetry() throws {
        let project = CollageProject(name: "Save retry", collage: Collage())
        try project.save()
        defer { try? project.delete() }
        let studio = Studio(project: project)
        studio.collage.layers.append(CollageLayer(text: "Keep these edits"))
        try FileManager.default.removeItem(at: project.assetsDirectory)
        try Data([0]).write(to: project.assetsDirectory)
        XCTAssertFalse(studio.save(final: true))
        XCTAssertNotNil(studio.message)
        XCTAssertEqual(studio.collage.layers.last?.text, "Keep these edits")
        try FileManager.default.removeItem(at: project.assetsDirectory)
        XCTAssertTrue(studio.save(final: true))
        XCTAssertEqual(try CollageProject.load(from: project.url).collage.layers.last?.text, "Keep these edits")
    }
    @MainActor func testCanvasUndoKeepsGuideDisplayPreferences() {
        let studio = Studio()
        studio.collage.homeScreenGuide = HomeScreenGuide(screenshot: Data([1]), size: WallpaperSize())
        studio.replaceCanvas { $0.changeCanvas(to: .square) }
        studio.collage.homeScreenGuide?.visible = false
        studio.collage.homeScreenGuide?.opacity = 0.2
        studio.undo()
        XCTAssertEqual(studio.collage.homeScreenGuide?.visible, false)
        XCTAssertEqual(studio.collage.homeScreenGuide?.opacity, 0.2)
        studio.redo()
        XCTAssertEqual(studio.collage.homeScreenGuide?.visible, false)
    }

}
