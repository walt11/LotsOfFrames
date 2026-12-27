import XCTest
import SwiftUI
@testable import LotsOfFrames

// Compare decoded pixels rather than platform-specific PNG metadata.
private extension UIImage {
    func renderedPixels() -> Data? {
        guard let image = cgImage else { return nil }
        let count = image.width * image.height * 4
        guard let context = CGContext(data: nil, width: image.width, height: image.height,
                                      bitsPerComponent: 8, bytesPerRow: image.width * 4,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
              let data = context.data else { return nil }
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return Data(bytes: data, count: count)
    }
}

private func assertSameRendering(_ first: Data, _ second: Data, _ name: String = "",
                                 file: StaticString = #filePath, line: UInt = #line) {
    guard first != second else { return }
    XCTAssertEqual(first.count, second.count, name, file: file, line: line)
    #if targetEnvironment(macCatalyst)
    // Core Graphics can dither gradients differently on consecutive Mac draws.
    // Each draw can round up or down by one level. Reject larger differences
    // and any sustained shift over the whole image.
    var largestDelta = 0
    var total = 0
    for (a, b) in zip(first, second) {
        let difference = abs(Int(a) - Int(b))
        largestDelta = max(largestDelta, difference)
        total += difference
    }
    XCTAssertLessThanOrEqual(largestDelta, 2, name, file: file, line: line)
    XCTAssertLessThan(total, first.count / 2, name, file: file, line: line)
    #else
    XCTAssertEqual(first, second, name, file: file, line: line)
    #endif
}

final class LotsOfFramesTests: XCTestCase {
    @MainActor func testLayoutCopyKeepsOriginalAndUsesIndependentHistory() async throws {
        let original = CollageProject(name: UUID().uuidString, collage: Collage())
        try original.save()
        defer {
            try? FileManager.default.removeItem(at: original.url)
            try? FileManager.default.removeItem(at: original.assetsDirectory)
        }
        let studio = Studio(project: original)
        studio.collage.layers.append(CollageLayer(text: "Keep this"))
        var layout = studio.collage
        layout.applyLayout(CollageTemplate.all[0], wallpaper: .thisDevice)
        let success = await studio.openLayoutCopy(layout)
        XCTAssertTrue(success)
        let copy = try XCTUnwrap(CollageProject.listProjects().0.first { $0.name == original.name + " copy" })
        defer {
            try? FileManager.default.removeItem(at: copy.url)
            try? FileManager.default.removeItem(at: copy.assetsDirectory)
        }
        XCTAssertTrue(studio.undoHistory.isEmpty)
        XCTAssertEqual(try CollageProject.load(from: copy.url).collage, layout)
        studio.collage.layers.append(CollageLayer(text: "Only in copy"))
        let saved = await studio.saveAsync()
        XCTAssertTrue(saved)
        XCTAssertEqual(try CollageProject.load(from: original.url).collage.layers.map(\.text), ["Keep this"])
        XCTAssertEqual(try CollageProject.load(from: copy.url).collage.layers.last?.text, "Only in copy")
    }

    @MainActor func testBackgroundDraftAndLayoutWarning() {
        let studio = Studio()
        let initial = studio.collage
        var draft = initial
        draft.backdrop = .designs
        draft.primary = .white
        draft.wallpaperDesign = WallpaperDesign.all[0].id
        XCTAssertEqual(studio.collage, initial)
        XCTAssertTrue(draft.hasDesign)
        var preview = draft
        preview.applyLayout(CollageTemplate.all[0], wallpaper: .thisDevice)
        XCTAssertTrue(preview.layoutSummary(replacing: draft, frames: 1).contains("background"))
        studio.replaceCanvas { $0 = draft }
        XCTAssertEqual(studio.undoHistory.count, 1)
        studio.undo()
        XCTAssertEqual(studio.collage, initial)
        studio.redo()
        XCTAssertEqual(studio.collage, draft)
    }

    func testLayoutApplicationPreservesDestinationAndSurplusPhotos() throws {
        var collage = Collage()
        collage.format = .wallpaper
        collage.wallpaper = WallpaperSize(width: 1206, height: 2622)
        for index in 0..<12 { _ = collage.addPhoto(Data([UInt8(index + 1)])) }
        let originals = collage.layers.compactMap(\.photo)
        collage.applyLayout(CollageTemplate.all[0], wallpaper: WallpaperSize(width: 1206, height: 2622))
        XCTAssertEqual(collage.format, .wallpaper)
        XCTAssertEqual(collage.wallpaper, WallpaperSize(width: 1206, height: 2622))
        XCTAssertEqual(collage.layers.compactMap(\.photo), originals)
        XCTAssertEqual(Set(collage.layers.map(\.id)).count, collage.layers.count)
    }

    @MainActor
    func testBuiltInWallpapersPersistAndRender() throws {
        XCTAssertEqual(Set(WallpaperDesign.all.map(\.id)).count, 102)
        let expected = [47, 10, 10, 10, 10, 5, 5, 5]
        for (collection, count) in zip(WallpaperDesign.collections, expected) {
            XCTAssertEqual(WallpaperDesign.all.filter { $0.collection == collection }.count, count, collection)
        }
        for design in WallpaperDesign.all {
            var collage = Collage()
            collage.backdrop = .designs
            collage.wallpaperDesign = design.id
            collage.primary = design.base
            collage.secondary = design.accent
            let restored = try JSONDecoder().decode(Collage.self, from: JSONEncoder().encode(collage))
            XCTAssertEqual(restored, collage)
            let renderer = ImageRenderer(content: WallpaperDesignView(design: design, base: design.base.color, accent: design.accent.color).frame(width: 180, height: 390))
            let image = try XCTUnwrap(renderer.uiImage)
            XCTAssertEqual(image.size, CGSize(width: 180, height: 390))
            let attachment = XCTAttachment(image: image)
            attachment.name = design.name
            attachment.lifetime = .keepAlways
            add(attachment)
        }
        var legacy = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(Collage())) as? [String: Any])
        legacy.removeValue(forKey: "wallpaperDesign")
        XCTAssertNil(try JSONDecoder().decode(Collage.self, from: JSONSerialization.data(withJSONObject: legacy)).wallpaperDesign)
    }

    @MainActor
    func testWallpaperRecoloringAndCanvasFormats() throws {
        // Every design must still use the selected colors, including special repeat layouts.
        for design in WallpaperDesign.all {
            for size in [CGSize(width: 240, height: 240), CGSize(width: 320, height: 180)] {
                let original = ImageRenderer(content: WallpaperDesignView(design: design, base: design.base.color, accent: design.accent.color).frame(width: size.width, height: size.height))
                let recolored = ImageRenderer(content: WallpaperDesignView(design: design, base: design.base.color, accent: .purple).frame(width: size.width, height: size.height))
                let image = try XCTUnwrap(original.uiImage, design.name)
                XCTAssertEqual(image.size, size, design.name)
                XCTAssertNotEqual(try XCTUnwrap(image.renderedPixels()), try XCTUnwrap(recolored.uiImage?.renderedPixels()), design.name)
            }
        }
    }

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
            return try XCTUnwrap(renderer.uiImage?.renderedPixels())
        }
        let normal = try render(focus: nil)
        XCTAssertNotEqual(normal, try render(focus: id))
        assertSameRendering(normal, try render(focus: nil))
        XCTAssertEqual(collage, original)
    }
    func testResizeAllowsTemplateFramesAndPreservesTextFontSize() {
        var text = CollageLayer()
        text.resize(by: 1.5)
        XCTAssertEqual(text.width, 0.72, accuracy: 0.0001)
        XCTAssertEqual(text.fontSize, 64)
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
            let beforeData = try XCTUnwrap(before.uiImage?.renderedPixels())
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
            assertSameRendering(beforeData, try XCTUnwrap(after.uiImage?.renderedPixels()), template.name)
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
            ImageRenderer(content:CanvasView(collage:.constant(value),selected:.constant(nil),editing:false).frame(width:200,height:400)).uiImage?.renderedPixels()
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
            ImageRenderer(content:CanvasView(collage:.constant(value),selected:.constant(nil),editing:true).frame(width:200,height:250)).uiImage?.renderedPixels()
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
            outputs.insert(try XCTUnwrap(renderer.uiImage?.renderedPixels()))
        }
        XCTAssertEqual(outputs.count, PhotoBorderStyle.allCases.count)
        var legacy = CollageLayer(photo: photo.pngData())
        XCTAssertNil(legacy.borderStyle)
        let old = ImageRenderer(content: FramedPhoto(image: photo, layer: legacy, width: 100, unit: 1))
        legacy.borderStyle = .solid
        let solid = ImageRenderer(content: FramedPhoto(image: photo, layer: legacy, width: 100, unit: 1))
        XCTAssertEqual(old.uiImage?.renderedPixels(), solid.uiImage?.renderedPixels())
    }

    func testGridPreservesPhotosAndFrameShapeAfterSaving() throws {
        let photos = (1...7).map { Data([UInt8($0)]) }
        let size = WallpaperSize(width: 1206, height: 2622)
        var project = CollageTemplate.booksRead.makeCollage(photos: photos)
        project.changeCanvas(to: .wallpaper, wallpaper: size)
        let grid = CollageTemplate.automaticGrid(count: photos.count, format: .wallpaper, wallpaper: size,
                                                 orientation: .landscape, spacingPercent: 3)
        project.applyLayout(grid, wallpaper: size)
        let saved = try JSONDecoder().decode(Collage.self, from: JSONEncoder().encode(project))
        XCTAssertEqual(saved.layers.compactMap(\.photo), photos)
        XCTAssertEqual(saved.exportSize, size.size)
        for (layer, slot) in zip(saved.layers, grid.slots) {
            XCTAssertEqual(layer.x, slot.x)
            XCTAssertEqual(layer.y, slot.y)
            XCTAssertEqual(layer.width, slot.width)
            XCTAssertEqual(try XCTUnwrap(layer.crop?.fixedRatio), 4.0 / 3, accuracy: 1e-8)
        }
    }

    func testGridOrientationAndSpacing() {
        let size = WallpaperSize(width: 1170, height: 2532)
        for format in CanvasFormat.allCases {
            let ratio = format == .wallpaper ? size.ratio : format.ratio
            for orientation in CollageTemplate.GridOrientation.allCases {
                for spacing in [0.0, 1.4, 4.0] {
                    let gap = spacing / 100 * min(1, ratio)
                    for count in [1, 2, 7, 12, 37, 99, 100] {
                        let grid = CollageTemplate.automaticGrid(count: count, format: format, wallpaper: size,
                                                                 orientation: orientation, spacingPercent: spacing)
                        XCTAssertEqual(grid.slots.count, count)
                        let rows = Dictionary(grouping: grid.slots, by: \.y)
                        var bottom: Double?
                        for y in rows.keys.sorted() {
                            let row = rows[y]!
                            XCTAssertEqual(row.first!.x + row.last!.x, 1, accuracy: 1e-8)
                            if let bottom { XCTAssertEqual(y - row[0].height / 2 - bottom, gap, accuracy: 1e-8) }
                            bottom = y + row[0].height / 2
                            var right: Double?
                            for slot in row {
                                XCTAssertGreaterThan(slot.width, 0)
                                XCTAssertGreaterThan(slot.height, 0)
                                XCTAssertLessThanOrEqual(abs(slot.x - 0.5) + slot.width / 2, 0.50000001)
                                XCTAssertLessThanOrEqual(abs(y - 0.5) + slot.height / 2, 0.50000001)
                                if let aspect = orientation.aspect {
                                    XCTAssertEqual(slot.width * ratio / slot.height, aspect, accuracy: 1e-8)
                                }
                                if let right { XCTAssertEqual((slot.x - slot.width / 2 - right) * ratio, gap, accuracy: 1e-8) }
                                right = slot.x + slot.width / 2
                            }
                        }
                    }
                }
            }
        }
    }

    func testGridBuilderFitsEveryPhotoCount() {
        let size = WallpaperSize(width: 1170, height: 2532)
        for format in CanvasFormat.allCases {
            let ratio = format == .wallpaper ? size.ratio : format.ratio
            for count in 1...100 {
                let grid = CollageTemplate.automaticGrid(count: count, format: format, wallpaper: size)
                XCTAssertEqual(grid.slots.count, count)
                let rows = Dictionary(grouping: grid.slots, by: \.y)
                let gap = grid.slots[0].y - grid.slots[0].height / 2
                XCTAssertGreaterThan(gap, 0)
                var bottom = 0.0
                for y in rows.keys.sorted() {
                    let row = rows[y]!
                    XCTAssertEqual(y - row[0].height / 2 - bottom, gap, accuracy: 1e-8)
                    var right = 0.0
                    for slot in row {
                        XCTAssertGreaterThan(slot.width, 0)
                        XCTAssertGreaterThan(slot.height, 0)
                        XCTAssertEqual((slot.x - slot.width / 2 - right) * ratio, gap, accuracy: 1e-8)
                        right = slot.x + slot.width / 2
                    }
                    XCTAssertEqual((1 - right) * ratio, gap, accuracy: 1e-8)
                    bottom = y + row[0].height / 2
                }
                XCTAssertEqual(1 - bottom, gap, accuracy: 1e-8)
            }
        }
    }

    @MainActor func testMonthlyTemplates() throws {
        let photos = (1...12).map { Data([UInt8($0)]) }
        XCTAssertEqual(CollageTemplate.monthly.count, 3)
        for template in CollageTemplate.monthly {
            let filled = template.makeCollage(photos: photos)
            XCTAssertEqual(filled.layers.compactMap(\.photo), photos)
            let layout = template.makeCollage()
            XCTAssertEqual(layout.emptySlots, 12)
            let labels = layout.layers.filter(\.isText).dropFirst()
            XCTAssertEqual(labels.map { $0.text.lowercased() },
                           "january february march april may june july august september october november december".split(separator: " ").map(String.init))
            for (slot, label) in zip(template.slots, labels) {
                XCTAssertEqual(slot.x, label.x)
                XCTAssertGreaterThan(label.y, slot.y + slot.height / 2)
                XCTAssertLessThan(label.textHeight(canvasRatio: layout.canvasRatio), 55, label.text)
            }
            let renderer = ImageRenderer(content: CanvasView(collage: .constant(layout), selected: .constant(nil), editing: false)
                .frame(width: 1080, height: 1080 / layout.canvasRatio))
            let preview = XCTAttachment(image: try XCTUnwrap(renderer.uiImage))
            preview.name = template.id
            preview.lifetime = .keepAlways
            add(preview)
        }
    }

    @MainActor func testBooksReadTemplate() throws {
        let template = try XCTUnwrap(CollageTemplate.all.first { $0.id == "books-read" })
        var journal = template.makeCollage()
        XCTAssertEqual(journal.format, .story)
        XCTAssertEqual(journal.wallpaperDesign, "starlit-library")
        XCTAssertEqual(journal.emptySlots, 16)
        let captions = journal.layers.filter(\.isText)
        XCTAssertEqual(captions.count, 2)
        XCTAssertTrue(captions[0].text.hasPrefix("Books Read in "))
        XCTAssertLessThan(captions[0].textHeight(canvasRatio: journal.canvasRatio), 150)
        var previews = Set<Data>()
        for design in WallpaperDesign.journals {
            var variant = journal
            variant.wallpaperDesign = design.id
            let restored = try JSONDecoder().decode(Collage.self, from: JSONEncoder().encode(variant))
            XCTAssertEqual(restored, variant)
            let renderer = ImageRenderer(content: CanvasView(collage: .constant(restored), selected: .constant(nil), editing: false)
                .frame(width: 1080, height: 1920))
            let image = try XCTUnwrap(renderer.uiImage)
            XCTAssertTrue(previews.insert(try XCTUnwrap(image.pngData())).inserted, design.name)
            let preview = XCTAttachment(image: image)
            preview.name = "BooksRead" + (try XCTUnwrap(design.border)).label
            preview.lifetime = .keepAlways
            add(preview)
        }
        for index in 0..<16 {
            let layer = journal.layers[index]
            XCTAssertEqual(try XCTUnwrap(layer.crop?.fixedRatio), 2.0 / 3, accuracy: 0.0001)
            XCTAssertEqual(layer.x, 0.194 + Double(index % 4) * 0.204, accuracy: 0.0001)
            XCTAssertEqual(layer.y, 0.27025 + Double(index / 4) * 0.1665, accuracy: 0.0001)
            XCTAssertEqual(journal.addPhoto(Data([UInt8(index)])), layer.id)
        }
        journal.layers[16].text = "Books Read in 2027"
        XCTAssertEqual(journal.photoCount, 16)
        XCTAssertEqual(journal.withoutEmptyFrames, journal)
        XCTAssertEqual(try JSONDecoder().decode(Collage.self, from: JSONEncoder().encode(journal)), journal)
    }

    func testAllTemplatesHaveUniqueLayoutsAndSafeFrames() throws {
        XCTAssertEqual(CollageTemplate.all.count, 57)
        XCTAssertEqual(Set(CollageTemplate.all.map(\.id)).count, 57)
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
        XCTAssertEqual(layouts.count, 57)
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
            XCTAssertNotEqual(try XCTUnwrap(red.uiImage?.renderedPixels()), try XCTUnwrap(blue.uiImage?.renderedPixels()), style.rawValue)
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
        XCTAssertEqual(CollageTemplate.cleanGrids.count, 10)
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

    @MainActor func testQuoteReferencePersistenceAndLegacyText() throws {
        let legacy = CollageLayer(text: "Plain text")
        let encoded = try JSONEncoder().encode(legacy)
        let decoded = try JSONDecoder().decode(CollageLayer.self, from: encoded)
        XCTAssertNil(decoded.textKind)
        XCTAssertNil(decoded.textAlignment)
        XCTAssertNil(decoded.reference)
        var quote = CollageLayer(text: "Make room for something good.")
        quote.textKind = .quote
        quote.textAlignment = .right
        quote.reference = TextReference(text: "A daily reminder", scale: 0.5, color: .peach, italic: true, leadingDash: true, spacing: 0.4)
        let project = CollageProject(name: "Quote", collage: Collage(layers: [quote]))
        defer { try? project.delete() }
        try project.save()
        XCTAssertEqual(try CollageProject.load(from: project.url).collage.layers[0], quote)
        let originalScale = quote.reference?.scale
        quote.resize(by: 1.5)
        XCTAssertEqual(quote.reference?.scale, originalScale)
        let template = SavedTemplate(name: "Quote layout", collage: project.collage)
        XCTAssertEqual(template.layout.layers[0].reference, quote.reference)
        let renderer = ImageRenderer(content: CanvasView(collage: .constant(project.collage), selected: .constant(nil), editing: false).frame(width: 400, height: 500))
        XCTAssertNotNil(renderer.uiImage)
    }

    @MainActor func testAllTypefaceChoicesAreAvailableAndPersist() throws {
        for typeface in Typeface.allCases {
            if let name = typeface.postScriptName { XCTAssertNotNil(UIFont(name: name, size: 24), name) }
            var layer = CollageLayer(text: "A few meaningful words")
            layer.typeface = typeface
            XCTAssertEqual(try JSONDecoder().decode(CollageLayer.self, from: JSONEncoder().encode(layer)).typeface, typeface)
            let renderer = ImageRenderer(content: Text(layer.text).font(typeface.font(size: 24)).frame(width: 300, height: 100))
            XCTAssertNotNil(renderer.uiImage, typeface.rawValue)
        }
    }

    @MainActor func testTextBoxReflowsAtFixedFontSize() throws {
        var text = CollageLayer(text: "These words wrap onto more lines when the text box becomes narrower.\nExplicit paragraph breaks stay intact.")
        text.width = 0.8
        func size(_ layer: CollageLayer) throws -> CGSize {
            let renderer = ImageRenderer(content: LayerView(layer: .constant(layer), canvas: CGSize(width: 1000, height: 1000), selected: false, editing: false, select: {}).fixedSize())
            return try XCTUnwrap(renderer.uiImage).size
        }
        let wide = try size(text)
        text.resize(by: 0.5)
        let narrow = try size(text)
        XCTAssertEqual(text.fontSize, 64)
        XCTAssertLessThan(narrow.width, wide.width)
        XCTAssertGreaterThan(narrow.height, wide.height)
        XCTAssertTrue(text.text.contains("\n"))
        let cross = CollageObject.cross.layer()
        XCTAssertEqual(try JSONDecoder().decode(CollageLayer.self, from: JSONEncoder().encode(cross)).object, .cross)
    }

}


final class ReviewRegressionTests: XCTestCase {
    @MainActor func testInspectorMergeKeepsConcurrentPhotoImport() {
        let studio = Studio()
        var slot = CollageLayer(); slot.photoPlaceholder = true
        studio.collage.layers = [slot]
        let original = studio.collage
        var draft = original; draft.layers[0].borderColor = .ink
        studio.collage.layers[0].photo = Data([1, 2, 3])
        studio.collage.layers.append(CollageObject.star.layer())
        studio.commitLayer(original: original, draft: draft, id: slot.id)
        XCTAssertEqual(studio.collage.layers.count, 2)
        XCTAssertEqual(studio.collage.layers[0].photo, Data([1, 2, 3]))
        XCTAssertEqual(studio.collage.layers[0].borderColor, .ink)
        studio.undo()
        XCTAssertEqual(studio.collage.layers[0].photo, Data([1, 2, 3]))
        XCTAssertEqual(studio.collage.layers.count, 2)
    }
    @MainActor func testOneGestureRemainsOneUndoAfterPause() async throws {
        let studio = Studio(); studio.collage.layers = [CollageLayer()]
        studio.beginEdit(); studio.collage.layers[0].x = 0.6
        try await Task.sleep(for: .milliseconds(650))
        studio.collage.layers[0].x = 0.7; studio.endEdit(); studio.undo()
        XCTAssertEqual(studio.collage.layers[0].x, 0.5)
        studio.redo(); XCTAssertEqual(studio.collage.layers[0].x, 0.7)
    }
    @MainActor func testCanvasUndoPreservesLaterBackgroundChange() {
        let studio = Studio()
        studio.replaceCanvas { $0.changeCanvas(to: .square) }
        studio.collage.primary = .ink
        studio.undo(); XCTAssertEqual(studio.collage.primary, .ink)
        studio.redo(); XCTAssertEqual(studio.collage.primary, .ink)
    }
    func testSavedWallpaperUsesSelectedDimensions() {
        var collage = CollageTemplate.wallpapers[0].makeCollage(wallpaper: WallpaperSize(width: 1080, height: 1920))
        collage.convertToFreeform()
        let template = SavedTemplate(name: "Wallpaper", collage: collage).template
        let result = template.makeCollage(wallpaper: WallpaperSize(width: 1290, height: 2796))
        XCTAssertEqual(result.exportSize, CGSize(width: 1290, height: 2796))
        XCTAssertEqual(result.layers.count, collage.layers.count)
        XCTAssertEqual(result.layers[0].x, collage.layers[0].x)
    }
    @MainActor func testTextOnlyTemplateCanBeSaved() throws {
        let previous = try? Data(contentsOf: SavedTemplate.fileURL)
        defer { if let previous { try? previous.write(to: SavedTemplate.fileURL) } else { try? FileManager.default.removeItem(at: SavedTemplate.fileURL) } }
        let studio = Studio(); let count = studio.customTemplates.count
        studio.collage.layers = [CollageLayer(text: "A verse")]
        studio.saveTemplate(name: "Words")
        XCTAssertEqual(studio.customTemplates.count, count + 1)
        XCTAssertEqual(studio.customTemplates.last?.layout.layers.first?.text, "A verse")
    }
    func testImportPreservesOriginalResolutionAndTransparency() throws {
        let format = UIGraphicsImageRendererFormat(); format.scale = 1; format.opaque = false
        let image = UIGraphicsImageRenderer(size: CGSize(width: 2600, height: 20), format: format).image { _ in }
        let data = try XCTUnwrap(image.pngData())
        let imported = try ImagePipeline.validate(data)
        XCTAssertEqual(imported, data)
        let decoded = try XCTUnwrap(UIImage(data: imported)?.cgImage)
        XCTAssertEqual(decoded.width, 2600)
        XCTAssertTrue([CGImageAlphaInfo.premultipliedLast, .premultipliedFirst, .first, .last].contains(decoded.alphaInfo))
        let preview = try XCTUnwrap(ImagePipeline.thumbnail(data, pixels: 200))
        XCTAssertEqual(preview.size.width, 200)
    }
    func testCorruptLegacyDraftDoesNotHideHealthyProjects() throws {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let legacy = folder.appending(path: "legacy.bad")
        try Data("bad json".utf8).write(to: legacy)
        let project = CollageProject(name: "Healthy", collage: Collage())
        try JSONEncoder().encode(project).write(to: folder.appending(path: "healthy.json"))
        let result = try CollageProject.listProjects(in: folder, legacyURL: legacy)
        XCTAssertEqual(result.0.map(\.name), ["Healthy"])
        XCTAssertFalse(result.1.isEmpty)
        XCTAssertEqual(try Data(contentsOf: legacy), Data("bad json".utf8))
    }
    func testGroupTransformAndSpacing() {
        let group = UUID()
        var a = CollageObject.square.layer(); a.x = 0.2; a.groupID = group
        var b = a; b.id = UUID(); b.x = 0.6
        var c = a; c.id = UUID(); c.x = 0.95; c.groupID = nil
        var collage = Collage(); collage.layers = [a, b, c]
        var moved = a; moved.x = 0.3
        collage.transformLayer(id: a.id, to: moved)
        XCTAssertEqual(collage.layers[1].x, 0.7, accuracy: 0.0001)
        XCTAssertEqual(collage.layers[2].x, 0.95)
        collage.align(Set(collage.layers.map(\.id)), action: "Space horizontally")
        XCTAssertEqual(collage.layers[1].x, 0.625, accuracy: 0.0001)
    }
    func testTextFitAndOverflow() {
        var text = CollageLayer(text: String(repeating: "A long sentence. ", count: 20))
        XCTAssertTrue(text.textOverflows(canvasRatio: 1))
        text.fitText = true; text.textBoxHeight = 0.3
        XCTAssertLessThan(text.fittedFontSize(canvasRatio: 1), text.fontSize)
        XCTAssertLessThanOrEqual(text.measuredTextHeight(font: text.fittedFontSize(canvasRatio: 1)), 301)
        XCTAssertFalse(text.textOverflows(canvasRatio: 1))
    }
    func testBackupAndDeletedProjectRoundTrip() throws {
        var collage = Collage(); collage.layers = [CollageLayer(text: "Keep me")]
        let project = CollageProject(name: "Recovery regression", collage: collage)
        try project.save()
        let backup = try project.exportBackup()
        defer { try? FileManager.default.removeItem(at: backup); try? FileManager.default.removeItem(at: project.url); try? FileManager.default.removeItem(at: project.assetsDirectory) }
        let decoded = try JSONDecoder().decode(CollageProject.self, from: Data(contentsOf: backup))
        XCTAssertEqual(decoded.collage, collage)
        try project.delete()
        XCTAssertFalse(FileManager.default.fileExists(atPath: project.url.path))
        let deletedURL = CollageProject.deletedURL(project.id)
        XCTAssertTrue(FileManager.default.fileExists(atPath: deletedURL.path))
        try CollageProject.restoreDeleted(deletedURL)
        XCTAssertEqual(try CollageProject.load(from: project.url).collage, collage)
        XCTAssertFalse(FileManager.default.fileExists(atPath: deletedURL.path))
    }

    @MainActor func testNewTextCanBeCommittedBehindExistingLayers() {
        let studio = Studio(); let photo = CollageLayer(photo: Data([1])); studio.collage.layers = [photo]
        let original = studio.collage
        let text = CollageLayer(text: "Behind")
        var draft = original; draft.layers.insert(text, at: 0)
        studio.commitLayer(original: original, draft: draft, id: text.id)
        XCTAssertEqual(studio.collage.layers.map(\.id), [text.id, photo.id])
    }
    func testDamagedPhotoProjectCanStillBeDeletedAndRecovered() throws {
        var collage = Collage(); collage.layers = [CollageLayer(photo: Data([9]))]
        let project = CollageProject(name: "Missing image recovery", collage: collage)
        try project.save()
        let metadata = try CollageProject.load(from: project.url, photos: false)
        let name = try XCTUnwrap(metadata.collage.layers[0].photoFile)
        try FileManager.default.removeItem(at: project.assetsDirectory.appending(path: name))
        defer { try? FileManager.default.removeItem(at: project.url); try? FileManager.default.removeItem(at: project.assetsDirectory); try? FileManager.default.removeItem(at: CollageProject.deletedURL(project.id)) }
        XCTAssertNoThrow(try project.delete())
        XCTAssertNoThrow(try CollageProject.restoreDeleted(CollageProject.deletedURL(project.id)))
        XCTAssertEqual(try CollageProject.load(from: project.url, photos: false).collage.layers[0].photoFile, name)
    }
    func testImportBackupCreatesIndependentProject() throws {
        let source = CollageProject(name: "Portable backup", collage: Collage())
        try source.save()
        let backup = try source.exportBackup()
        let before = Set(try FileManager.default.contentsOfDirectory(at: CollageProject.directory, includingPropertiesForKeys: nil))
        try CollageProject.importBackup(backup)
        let after = Set(try FileManager.default.contentsOfDirectory(at: CollageProject.directory, includingPropertiesForKeys: nil))
        let created = after.subtracting(before)
        defer {
            for url in created { try? FileManager.default.removeItem(at: url) }
            try? FileManager.default.removeItem(at: backup); try? FileManager.default.removeItem(at: source.url); try? FileManager.default.removeItem(at: source.assetsDirectory)
        }
        let importedURL = try XCTUnwrap(created.first { $0.pathExtension == "json" })
        let imported = try CollageProject.load(from: importedURL)
        XCTAssertNotEqual(imported.id, source.id); XCTAssertEqual(imported.collage, source.collage)
    }

    @MainActor func testAsyncSavePersistsEditsWithoutRewritingUnchangedProject() async throws {
        let project = CollageProject(name: "Async save", collage: Collage())
        try project.save()
        defer { try? FileManager.default.removeItem(at: project.url); try? FileManager.default.removeItem(at: project.assetsDirectory) }
        let studio = Studio(project: project)
        let unchanged = await studio.saveAsync()
        XCTAssertTrue(unchanged)
        XCTAssertEqual(try CollageProject.load(from: project.url).modified, project.modified)
        studio.collage.layers.append(CollageLayer(text: "First"))
        let saved = await studio.saveAsync(); XCTAssertTrue(saved)
        studio.collage.layers[0].text = "Latest"
        let latest = await studio.saveAsync(final: true); XCTAssertTrue(latest)
        XCTAssertEqual(try CollageProject.load(from: project.url).collage.layers[0].text, "Latest")
    }
}

#if targetEnvironment(macCatalyst)
final class DesktopTests: XCTestCase {
    func testPhoneWallpaperExports() {
        let presets = PhoneWallpaperPreset.iPhones + PhoneWallpaperPreset.otherPhones
        XCTAssertEqual(Set(presets.map(\.id)).count, presets.count)
        var collage = CollageTemplate.booksRead.makeCollage()
        for preset in presets {
            collage.changeCanvas(to: .wallpaper, wallpaper: preset.size)
            XCTAssertEqual(collage.exportSize, preset.size.size)
        }
    }

    @MainActor func testDesktopLibraryAndSetup() async throws {
        let size = PhoneWallpaperPreset.iPhones[0].size
        let grid = CollageTemplate.automaticGrid(count: 7, format: .wallpaper, wallpaper: size)
        try await capture(TemplatePreviewSheet(template: grid, result: grid.makeCollage(wallpaper: size),
                                               buildingGrid: true, current: nil, canCopy: false,
                                               apply: { _, _, _ in }, cancel: {}).frame(width: 875, height: 600),
                          name: "DesktopGrid")
        try await capture(DesktopSetup(name: .constant(""), format: .constant(.wallpaper),
                                       wallpaper: .constant(size), blank: {}, template: {})
            .frame(width: 740, height: 500), name: "DesktopPhone")
        try await capture(ProjectsView(), name: "DesktopLibrary")
        let journal = CollageTemplate.booksRead.makeCollage()
        let editor = Studio()
        editor.collage = journal
        editor.selected = journal.layers.last?.id
        try await capture(EditorView(studio: editor, title: "Reading journal").frame(width: 1040, height: 680), name: "DesktopCompact")
        editor.selected = journal.layers.first?.id
        try await capture(EditorView(studio: editor, title: "Reading journal"), name: "DesktopFrame")
        try await capture(NavigationStack {
            LayerEditingSession(collage: journal, id: journal.layers.last!.id, addingText: false,
                                commit: { _, _, _ in }, cancel: {}).navigationTitle("Edit layer")
                .navigationBarTitleDisplayMode(.inline)
        }.frame(width: 980, height: 680), name: "DesktopDetails")
        let art = ImageRenderer(content: CanvasView(collage: .constant(journal), selected: .constant(nil),
                                                    editing: false).frame(width: 540, height: 960))
        var sample = Collage()
        let photoID = try XCTUnwrap(sample.addPhoto(try XCTUnwrap(art.uiImage?.pngData())))
        try await capture(NavigationStack {
            LayerEditingSession(collage: sample, id: photoID, commit: { _, _, _ in }, cancel: {})
                .navigationTitle("Edit layer").navigationBarTitleDisplayMode(.inline)
        }.frame(width: 980, height: 710), name: "DesktopPhotoPreview")
        try await capture(DesktopSetup(name: .constant(""), format: .constant(.portrait),
                                       wallpaper: .constant(.thisDevice), blank: {}, template: {})
            .frame(width: 740, height: 500), name: "DesktopSetup")
        try await capture(TemplateGallery(apply: { _, _, _ in }).frame(width: 960, height: 660),
                          name: "DesktopTemplates")
        try await capture(BackgroundSession(draft: CollageTemplate.booksRead.makeCollage(), cancel: {}, apply: { _ in })
            .frame(width: 960, height: 640), name: "DesktopBackground")
    }

    @MainActor private func capture<Content: View>(_ content: Content, name: String) async throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        defer { window.isHidden = true }
        let host = UIHostingController(rootView: content.tint(StudioDesign.accent).preferredColorScheme(.light))
        window.rootViewController = host
        window.isHidden = false
        try await Task.sleep(for: .milliseconds(750))
        let view = try XCTUnwrap(host.view)
        let image = UIGraphicsImageRenderer(bounds: view.bounds).image { _ in
            view.drawHierarchy(in: view.bounds, afterScreenUpdates: true)
        }
        let shot = XCTAttachment(image: image)
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    @MainActor func testDesktopEditor() async throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        let project = CollageProject(name: "Reading journal", collage: CollageTemplate.booksRead.makeCollage())
        defer {
            window.isHidden = true
            try? project.delete()
        }
        let host = UIHostingController(rootView: EditorView(project: project).tint(StudioDesign.accent))
        window.rootViewController = host
        window.isHidden = false
        try await Task.sleep(for: .milliseconds(900))
        let view = try XCTUnwrap(host.view)
        XCTAssertGreaterThan(view.bounds.width, 900)
        let image = UIGraphicsImageRenderer(bounds: view.bounds).image { _ in
            view.drawHierarchy(in: view.bounds, afterScreenUpdates: true)
        }
        let shot = XCTAttachment(image: image)
        shot.name = "DesktopEditor"
        shot.lifetime = .keepAlways
        add(shot)
        let data = try XCTUnwrap(image.pngData())
        let photo = try await ImagePipeline.load(data)
        XCTAssertEqual(photo, data)
    }
}
#endif
