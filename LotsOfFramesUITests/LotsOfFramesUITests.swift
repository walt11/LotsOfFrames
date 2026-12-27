import XCTest

final class LotsOfFramesUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    // MARK: Helpers

    private func launch(_ arguments: [String] = ["--uitesting"]) -> XCUIApplication {
        let app = XCUIApplication(); app.launchArguments = arguments; app.launch()
        return app
    }
    /// Opens an item from the Canvas menu above the canvas.
    private func canvasMenu(_ app: XCUIApplication, _ item: String) {
        if item == "Templates…" { app.buttons["Templates"].tap(); return }
        if item == "Select objects…" { app.buttons["Arrange objects"].tap(); return }
        let settings = app.buttons["Canvas settings"]
        XCTAssertTrue(settings.waitForExistence(timeout: 5))
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hittable == true"), object: settings)
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 5), .completed)
        settings.tap()
        XCTAssertTrue(app.navigationBars["Canvas size"].waitForExistence(timeout: 5))
        if item == "Canvas size…" { return }
        let button = app.buttons[item]
        for _ in 0..<3 where !button.isHittable { app.swipeUp() }
        XCTAssertTrue(button.waitForExistence(timeout: 3), item)
        button.tap()
    }
    private func addContent(_ app: XCUIApplication, _ kind: String) {
        app.buttons["Add content"].firstMatch.tap()
        XCTAssertTrue(app.buttons[kind].waitForExistence(timeout: 3))
        app.buttons[kind].tap()
        let title = kind == "Add text" ? "Add text" : "Add stickers"
        XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: 4))
    }
    private func deleteSelection(_ app: XCUIApplication) {
        app.buttons["Selection actions"].tap()
        app.buttons["Delete"].tap()
    }
    /// Opens an item from the Export menu.
    private func exportMenu(_ app: XCUIApplication, _ item: String) {
        app.buttons["Export collage"].tap()
        let button = app.buttons[item]
        XCTAssertTrue(button.waitForExistence(timeout: 3), item)
        button.tap()
    }
    /// Double-tapping a layer opens the layer editor.
    private func openEditor(_ app: XCUIApplication, _ layer: XCUIElement) {
        XCTAssertTrue(layer.waitForExistence(timeout: 4))
        layer.doubleTap()
        XCTAssertTrue(app.navigationBars["Edit layer"].waitForExistence(timeout: 4))
    }
    private func element(_ app: XCUIApplication, label: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch
    }
    private func position(_ value: Any?) -> String? { (value as? String)?.components(separatedBy: ";").first }
    private func undoEverything(_ app: XCUIApplication) {
        let undo = app.buttons["Undo"]
        while undo.isEnabled { undo.tap() }
    }
    private func attach(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); attachment.name = name; attachment.lifetime = .keepAlways; add(attachment)
    }

    func testBackgroundCancelAndUndo() {
        let app = launch()
        XCTAssertTrue(app.buttons["Add your first photo"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["Add content"].exists)
        app.buttons["Backgrounds"].tap()
        app.buttons["Designs"].tap()
        app.buttons["Cancel"].tap()
        XCTAssertFalse(app.buttons["Undo"].isEnabled)
        app.buttons["Backgrounds"].tap()
        XCTAssertTrue(app.buttons["Gradient"].isSelected)
        app.buttons["Designs"].tap()
        app.buttons["Apply"].tap()
        XCTAssertTrue(app.buttons["Undo"].isEnabled)
        app.buttons["Undo"].tap()
        XCTAssertTrue(app.buttons["Add your first photo"].exists)
    }

    func testGridBuilder() {
        let app = launch()
        app.buttons["Templates"].tap()
        app.buttons["buildGrid"].tap()
        app.steppers.firstMatch.buttons["Increment"].tap()
        XCTAssertTrue(app.sliders["Number of photos"].exists)
        app.segmentedControls.buttons["Portrait"].tap()
        app.sliders["Frame spacing"].adjust(toNormalizedSliderPosition: 0.75)
        XCTAssertTrue(app.buttons["Reset"].isEnabled)
        attach(app, "GridPortrait")
        app.segmentedControls.buttons["Landscape"].tap()
        app.buttons["Reset"].tap()
        XCTAssertFalse(app.buttons["Reset"].isEnabled)
        attach(app, "GridBuilder")
        app.buttons["Use grid"].tap()
        XCTAssertTrue(app.navigationBars["Templates"].waitForNonExistence(timeout: 15))
        let frames = app.buttons.matching(identifier: "Choose photo for empty frame")
        XCTAssertTrue(frames.firstMatch.waitForExistence(timeout: 10))
        XCTAssertEqual(frames.count, 7)
        attach(app, "GridBuilderEditor")
    }

    func testMonthlyTemplate() {
        let app = launch()
        app.buttons["Templates"].tap()
        let search = app.textFields["templateSearch"]
        search.tap()
        search.typeText("monthly\n")
        app.buttons["template-monthly-portrait"].tap()
        let year = Calendar(identifier: .gregorian).component(.year, from: Date())
        app.steppers.firstMatch.buttons["Decrement"].tap()
        app.buttons["Use template"].tap()
        XCTAssertTrue(app.navigationBars["Templates"].waitForNonExistence(timeout: 15))
        XCTAssertTrue(app.buttons["My Year in Photos  \(year - 1)"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.buttons.matching(identifier: "Choose photo for empty frame").count, 12)
        attach(app, "monthly-editor")
    }

    func testBooksReadTemplate() {
        let app = launch()
        canvasMenu(app, "Canvas size…")
        app.buttons["Canvas, Portrait"].tap()
        app.buttons["Story"].tap()
        app.buttons["Done"].tap()
        app.buttons["Templates"].tap()
        app.buttons["collection-Clean grids"].tap()
        app.buttons["template-books-read"].tap()
        XCTAssertTrue(app.buttons["Use template"].waitForExistence(timeout: 8))
        app.buttons["pattern-Books"].tap()
        XCTAssertTrue(app.buttons["pattern-Books"].isSelected)
        attach(app, "BooksReadGallery")
        app.buttons["Use template"].tap()
        XCTAssertTrue(app.navigationBars["Templates"].waitForNonExistence(timeout: 15))
        let frame = app.buttons.matching(identifier: "Choose photo for empty frame")
        XCTAssertTrue(frame.firstMatch.waitForExistence(timeout: 15))
        XCTAssertEqual(frame.count, 16)
        attach(app, "BooksReadEditor")
        app.buttons["Backgrounds"].tap()
        XCTAssertTrue(app.buttons["pattern-Books"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["pattern-Books"].isSelected)
        app.buttons["pattern-Moons"].tap()
        attach(app, "BooksReadPicker")
        app.buttons["Apply"].tap()
        app.buttons["Backgrounds"].tap()
        XCTAssertTrue(app.buttons["pattern-Moons"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["pattern-Moons"].isSelected)
        app.buttons["Cancel"].tap()
        openEditor(app, app.buttons["My reading journal"])
        XCTAssertTrue(app.textFields["layerText"].waitForExistence(timeout: 4))
        app.buttons["cancelLayerEdits"].tap()
        app.buttons["Add content"].tap()
        XCTAssertTrue(app.buttons["Fill 16 frames"].waitForExistence(timeout: 4))
    }

    func testStudioWalkthrough() {
        let app = launch(["--uitesting", "--photo-fixture"])
        attach(app, "Studio workspace")
        app.buttons["Backgrounds"].tap()
        app.buttons["Designs"].tap()
        XCTAssertTrue(app.textFields["Search 102 wallpapers"].waitForExistence(timeout: 4))
        attach(app, "Studio backgrounds")
        app.textFields["Search 102 wallpapers"].tap()
        app.textFields["Search 102 wallpapers"].typeText("Sage Leaves\n")
        app.buttons["Sage Leaves"].tap()
        app.buttons["Apply"].tap()
        app.buttons["Export collage"].tap()
        XCTAssertTrue(app.buttons["Save to Photos"].waitForExistence(timeout: 4))
        attach(app, "Studio export")
        app.buttons["Done"].tap()
        app.buttons["Add content"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Add stickers"].waitForExistence(timeout: 3))
        attach(app, "Studio add content")
    }

    // MARK: Projects

    func testWallpaperKeyboardCanBeDismissed() {
        let app = launch([])
        app.buttons["New project"].tap()
        app.buttons["Device wallpaper"].tap()
        for field in ["wallpaperWidth", "wallpaperHeight"] {
            app.textFields[field].tap()
            XCTAssertTrue(app.buttons["dismissDimensionKeyboard"].waitForExistence(timeout: 4))
            app.buttons["dismissDimensionKeyboard"].tap()
            XCTAssertFalse(app.keyboards.firstMatch.exists)
        }
    }
    func testProjectSelectionDeletionAndCancel() {
        let app = launch([])
        let original = "Library " + UUID().uuidString.prefix(6)
        let names = [original + " copy", original]
        app.buttons["New project"].tap()
        app.buttons["Continue"].tap()
        let nameField = app.textFields["Untitled project"]
        nameField.tap()
        nameField.typeText(original + "\n")
        app.buttons["Blank canvas"].tap()
        XCTAssertTrue(app.buttons["Projects"].waitForExistence(timeout: 8))
        // Start from a fresh library and verify the saved project can be duplicated.
        app.terminate()
        app.launch()
        let actions = app.buttons["Actions for " + original]
        XCTAssertTrue(actions.waitForExistence(timeout: 8))
        actions.tap()
        app.buttons["Duplicate"].tap()
        XCTAssertTrue(app.buttons["Actions for " + names[0]].waitForExistence(timeout: 8))
        let search = app.textFields["Search projects"]
        search.tap()
        search.typeText(names[0] + "\n")
        app.buttons["Select"].tap()
        let selectResult = app.buttons["Select 1 result"]
        XCTAssertTrue(selectResult.waitForExistence(timeout: 4))
        selectResult.tap()
        XCTAssertTrue(app.buttons["Delete (1)"].exists)
        app.buttons["Delete (1)"].tap()
        app.alerts.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons[names[0]].exists)
        app.buttons["Delete (1)"].tap()
        app.alerts.buttons["Delete"].tap()
        let undo = app.buttons["Undo"]
        XCTAssertTrue(undo.waitForExistence(timeout: 5))
        undo.tap()
        XCTAssertTrue(app.buttons["Actions for \(names[0])"].waitForExistence(timeout: 5))
        app.buttons["Clear search"].tap()
        XCTAssertTrue(app.buttons["Actions for \(names[1])"].waitForExistence(timeout: 5))
        for name in names {
            app.buttons["Actions for \(name)"].tap()
            app.buttons["Delete project"].tap()
            app.alerts.buttons["Delete"].tap()
            XCTAssertTrue(app.staticTexts[name].waitForNonExistence(timeout: 5))
        }
    }
    func testProjectsCreateReopenAndDuplicate() {
        let app = launch([])
        XCTAssertTrue(app.buttons["New project"].waitForExistence(timeout: 5))
        app.buttons["New project"].tap()
        app.buttons["Continue"].tap()
        let name = "Project UI check " + UUID().uuidString.prefix(4)
        app.textFields["Untitled project"].tap()
        app.textFields["Untitled project"].typeText(name)
        app.buttons["Blank canvas"].tap()
        XCTAssertTrue(app.buttons["Projects"].waitForExistence(timeout: 5))
        addContent(app, "Add text")
        app.typeText("Summer memories")
        app.buttons["Add"].tap()
        app.buttons["Projects"].tap()
        XCTAssertTrue(app.staticTexts[name].waitForExistence(timeout: 5))
        app.terminate(); app.launch()
        app.staticTexts[name].firstMatch.tap()
        XCTAssertTrue(app.buttons["Summer memories"].waitForExistence(timeout: 5))
        attach(app, "Reopened project")
        app.buttons["Projects"].tap()
        app.buttons["Actions for \(name)"].tap()
        app.buttons["Duplicate"].tap()
        let copy = name + " copy"
        XCTAssertTrue(app.staticTexts[copy].waitForExistence(timeout: 5))
        attach(app, "Projects with thumbnails")
        for project in [copy, name] {
            app.buttons["Actions for \(project)"].tap()
            app.buttons["Delete project"].tap()
            app.alerts.buttons["Delete"].tap()
            XCTAssertTrue(app.staticTexts[project].waitForNonExistence(timeout: 5))
        }
    }
    func testTemplateUsesChosenCanvasInNewProject() {
        let app = launch([])
        app.buttons["New project"].tap()
        app.buttons["Continue"].tap()
        let name = "Shape check " + UUID().uuidString.prefix(4)
        app.textFields["Untitled project"].tap()
        app.textFields["Untitled project"].typeText(name)
        app.buttons["Change canvas"].tap()
        app.buttons["Continue"].tap()
        XCTAssertEqual(app.textFields["Untitled project"].value as? String, name)
        app.buttons["Choose a template"].tap()
        // Companions is a landscape template; the default format choice is Portrait.
        let template = app.buttons["template-companions"]
        XCTAssertTrue(template.waitForExistence(timeout: 4))
        template.tap()
        app.buttons["Use template"].tap()
        let frame = app.buttons["Empty photo frame"].firstMatch
        XCTAssertTrue(frame.waitForExistence(timeout: 5))
        canvasMenu(app, "Canvas size…")
        XCTAssertTrue(app.buttons["Canvas, Portrait"].waitForExistence(timeout: 3))
        app.buttons["Done"].tap()
        app.buttons["Projects"].tap()
        app.buttons["Actions for \(name)"].tap()
        app.buttons["Delete project"].tap()
        app.alerts.buttons["Delete"].tap()
    }

    // MARK: Canvas editing

    func testFramePreviewCancelAndFullScreen() {
        let app = launch(["--uitesting", "--photo-fixture"])
        let photo = app.buttons["Photo layer"]
        XCTAssertTrue(photo.waitForExistence(timeout: 5))
        let original = photo.value as? String
        openEditor(app, photo)
        XCTAssertTrue(app.buttons["frame-None"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.descendants(matching: .any)["selectedLayerDetail"].exists)
        XCTAssertTrue(app.segmentedControls.buttons["Collage"].exists)
        XCTAssertLessThan(app.buttons["inspectorFrame"].frame.minX, app.buttons["inspectorLayout"].frame.minX)
        // Cancel sits on the leading side, Done on the trailing side.
        XCTAssertLessThan(app.buttons["cancelLayerEdits"].frame.midX, app.buttons["Done"].frame.midX)
        app.buttons["frame-None"].tap()
        app.buttons["inspectorLayout"].tap()
        app.sliders["Photo size"].adjust(toNormalizedSliderPosition: 0.8)
        app.buttons["cancelLayerEdits"].tap()
        XCTAssertTrue(app.navigationBars["Edit layer"].waitForNonExistence(timeout: 5))
        XCTAssertEqual(photo.value as? String, original)
        openEditor(app, photo)
        XCTAssertTrue(app.buttons["frame-Solid"].isSelected)
        app.buttons["frame-None"].tap()
        app.buttons["Done"].tap()
        openEditor(app, photo)
        XCTAssertTrue(app.buttons["frame-None"].isSelected)
        app.buttons["cancelLayerEdits"].tap()
        let before = photo.frame.width
        app.buttons["Full screen canvas"].tap()
        XCTAssertFalse(app.buttons["Add content"].firstMatch.exists)
        XCTAssertGreaterThan(photo.frame.width, before)
        let start = photo.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 25, dy: 30)))
        XCTAssertNotEqual(photo.value as? String, original)
        attach(app, "Full screen canvas")
        app.buttons["Exit full screen"].tap()
        XCTAssertTrue(app.buttons["Add content"].firstMatch.exists)
        openEditor(app, photo)
        attach(app, "Frame previews and Cancel")
        app.buttons["inspectorArrange"].tap()
        app.buttons["Delete layer"].tap()
        XCTAssertTrue(app.staticTexts["Layer removed"].exists)
        app.buttons["cancelLayerEdits"].tap()
        XCTAssertTrue(photo.exists)
        addContent(app, "Add text")
        XCTAssertTrue(app.textFields["layerText"].waitForExistence(timeout: 3))
        app.buttons["cancelLayerEdits"].tap()
        XCTAssertFalse(app.buttons["Summer memories"].exists)
    }
    func testSmallGridSelectionFitsFrame() {
        let app = launch(["--uitesting", "--photo-fixture", "--grid-fixture"])
        let photo = app.buttons["Photo layer"]
        XCTAssertTrue(photo.waitForExistence(timeout: 8))
        let resize = element(app, label: "Resize selected layer")
        XCTAssertTrue(resize.waitForExistence(timeout: 3))
        attach(app, "GridSelection")
        for label in ["Edit selected layer", "Rotate selected layer", "Resize selected layer"] {
            let handle = element(app, label: label)
            XCTAssertTrue(handle.exists)
            XCTAssertTrue(photo.frame.insetBy(dx: -1, dy: -1).contains(handle.frame), label)
        }
        let neighbor = app.buttons.matching(identifier: "Choose photo for empty frame").firstMatch
        XCTAssertTrue(neighbor.isHittable)
        XCTAssertFalse(neighbor.frame.intersects(photo.frame.insetBy(dx: 1, dy: 1)))
        let original = photo.value as? String
        let start = resize.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(forDuration: 0.2, thenDragTo: start.withOffset(CGVector(dx: -8, dy: -8)))
        XCTAssertNotEqual(photo.value as? String, original)
        XCTAssertEqual(position(photo.value), position(original))
    }

    func testDirectManipulationAndUndo() {
        let app = launch(["--uitesting", "--photo-fixture"])
        let photo = app.buttons["Photo layer"]
        XCTAssertTrue(photo.waitForExistence(timeout: 5))
        let original = photo.value as? String
        let resize = element(app, label: "Resize selected layer")
        XCTAssertTrue(resize.exists)
        let start = resize.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 35, dy: 25)))
        XCTAssertNotEqual(photo.value as? String, original)
        XCTAssertEqual(position(photo.value), position(original), "Resizing must not move the photo")
        app.buttons["Undo"].tap()
        XCTAssertEqual(photo.value as? String, original)
        app.buttons["Redo"].tap()
        XCTAssertNotEqual(photo.value as? String, original)
        let beforeMove = photo.value as? String
        let center = photo.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        center.press(forDuration: 0.1, thenDragTo: center.withOffset(CGVector(dx: -25, dy: 30)))
        XCTAssertNotEqual(photo.value as? String, beforeMove)
        let beforeRotate = photo.value as? String
        let rotate = element(app, label: "Rotate selected layer")
        let rotationStart = rotate.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        rotationStart.press(forDuration: 0.1, thenDragTo: rotationStart.withOffset(CGVector(dx: 15, dy: 35)))
        XCTAssertNotEqual((photo.value as? String)?.components(separatedBy: ";").last, beforeRotate?.components(separatedBy: ";").last, "The rotation handle must change the angle")
        XCTAssertEqual(position(photo.value), position(beforeRotate), "Rotation must not move the photo")
        // The handles follow the rotated layer, so resizing still works after rotating.
        let rotated = photo.value as? String
        let rotatedResize = element(app, label: "Resize selected layer").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        rotatedResize.press(forDuration: 0.1, thenDragTo: rotatedResize.withOffset(CGVector(dx: 30, dy: 30)))
        XCTAssertNotEqual(photo.value as? String, rotated, "The resize handle must work on a rotated layer")
        app.buttons["Undo"].tap()
        app.buttons["Undo"].tap()
        XCTAssertEqual(photo.value as? String, beforeRotate)
        openEditor(app, photo)
        XCTAssertTrue(app.buttons["inspectorCrop"].waitForExistence(timeout: 3))
        app.buttons["Done"].tap()
        app.buttons["Selection actions"].tap()
        app.buttons["Duplicate"].tap()
        XCTAssertEqual(app.buttons.matching(identifier: "Photo layer").count, 2)
        deleteSelection(app)
        XCTAssertEqual(app.buttons.matching(identifier: "Photo layer").count, 1)
        app.buttons["Undo"].tap()
        XCTAssertEqual(app.buttons.matching(identifier: "Photo layer").count, 2)
        attach(app, "Direct manipulation editor")
    }
    func testDraggingSnapsToCanvasCenter() {
        let app = launch(["--uitesting", "--photo-fixture"])
        let photo = app.buttons["Photo layer"]
        XCTAssertTrue(photo.waitForExistence(timeout: 5))
        XCTAssertTrue(position(photo.value)?.hasSuffix("50, 50") == true)
        // A small sideways nudge stays on the vertical center line while the photo moves down.
        let center = photo.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        center.press(forDuration: 0.1, thenDragTo: center.withOffset(CGVector(dx: 4, dy: 70)))
        let moved = position(photo.value)
        XCTAssertTrue(moved?.contains("Position 50,") == true, "Expected to snap to the center line, got \(moved ?? "nil")")
        XCTAssertFalse(moved?.hasSuffix(", 50") == true)
    }
    func testTemplateUndoAndBlankSlate() {
        let app = launch()
        canvasMenu(app, "Templates…")
        app.buttons["collection-Clean grids"].tap()
        app.buttons["template-center-note"].tap()
        app.buttons["Use template"].tap()
        XCTAssertTrue(app.buttons["our story"].waitForExistence(timeout: 3))
        app.buttons["our story"].tap()
        XCTAssertTrue(app.buttons["Selection actions"].waitForExistence(timeout: 3))
        deleteSelection(app)
        XCTAssertFalse(app.buttons["our story"].exists)
        addContent(app, "Add text")
        XCTAssertFalse(app.buttons["Add"].isEnabled)
        app.buttons["Cancel"].tap()
        XCTAssertFalse(app.buttons["Summer memories"].exists)
        addContent(app, "Add text")
        app.typeText("Summer memories")
        app.buttons["Add"].tap()
        canvasMenu(app, "Blank slate")
        app.buttons["Cancel"].tap()
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["Summer memories"].exists)
        canvasMenu(app, "Blank slate")
        app.buttons["Reset canvas"].tap()
        XCTAssertFalse(app.buttons["Summer memories"].exists)
        XCTAssertFalse(app.buttons["Empty photo frame"].exists)
        // Undo brings back the whole canvas, including the template's frames.
        app.buttons["Undo"].tap()
        XCTAssertTrue(app.buttons["Summer memories"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Empty photo frame"].exists)
        undoEverything(app)
        XCTAssertFalse(app.buttons["Empty photo frame"].exists)
    }
    func testTemplateFramesMoveAndExportWithEmptyFrames() {
        let app = launch()
        canvasMenu(app, "Templates…")
        XCTAssertTrue(app.buttons["template-heirloom"].waitForExistence(timeout: 4))
        attach(app, "Template gallery")
        app.buttons["template-heirloom"].tap()
        app.buttons["Use template"].tap()
        let frame = app.buttons["Empty photo frame"].firstMatch
        XCTAssertTrue(frame.waitForExistence(timeout: 3))
        let original = frame.value as? String
        // Drag from the upper part of the frame, away from its Choose photo button.
        let start = frame.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2))
        start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 45, dy: 35)))
        XCTAssertNotEqual(frame.value as? String, original, "Template frames can be moved")
        app.buttons["Undo"].tap()
        XCTAssertEqual(frame.value as? String, original)
        exportMenu(app, "Share image")
        let alert = app.alerts["1 frame is still empty"]
        XCTAssertTrue(alert.waitForExistence(timeout: 3))
        XCTAssertTrue(alert.buttons["Export without empty frames"].exists)
        alert.buttons["Cancel"].tap()
        XCTAssertTrue(frame.exists)
    }
    func testInsertAndEditStickers() {
        let app = launch()
        addContent(app, "Add stickers")
        XCTAssertTrue(app.buttons["insert-Heart"].waitForExistence(timeout: 3))
        app.buttons["insert-Heart"].tap()
        let heart = app.buttons["Heart"]
        XCTAssertTrue(heart.waitForExistence(timeout: 3))
        let originalPosition = heart.value as? String
        let center = heart.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        center.press(forDuration: 0.1, thenDragTo: center.withOffset(CGVector(dx: 35, dy: -20)))
        XCTAssertNotEqual(heart.value as? String, originalPosition)
        app.sliders["Selected layer size"].adjust(toNormalizedSliderPosition: 0.3)
        openEditor(app, heart)
        XCTAssertTrue(app.buttons["inspectorSticker"].waitForExistence(timeout: 3))
        app.switches["Outline only"].tap()
        app.buttons["inspectorLayout"].tap()
        XCTAssertTrue(app.sliders["Sticker size"].exists)
        app.buttons["Done"].tap()
        addContent(app, "Add stickers")
        app.buttons["Emojis"].tap()
        app.buttons["Add 😊"].tap()
        XCTAssertTrue(app.buttons["Emoji"].waitForExistence(timeout: 3))
        addContent(app, "Add stickers")
        app.buttons["Decorations"].tap()
        app.buttons["insert-Tape strip"].tap()
        XCTAssertTrue(app.buttons["Tape strip"].waitForExistence(timeout: 3))
        attach(app, "Stickers on canvas")
        deleteSelection(app)
        XCTAssertFalse(app.buttons["Tape strip"].exists)
        XCTAssertTrue(heart.exists)
        XCTAssertTrue(app.buttons["Emoji"].exists)
    }
    func testHomeScreenshotToggle() {
        let app = launch(["--uitesting", "--home-guide-fixture"])
        app.buttons["Show selected background"].tap()
        XCTAssertTrue(app.buttons["Show Home Screen screenshot"].exists)
        app.buttons["Show Home Screen screenshot"].tap()
        canvasMenu(app, "Home Screen screenshot…")
        XCTAssertTrue(app.buttons["Choose Home Screen screenshot"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.switches["showHomeScreenshot"].exists)
        app.buttons["Remove screenshot"].tap()
        XCTAssertFalse(app.switches["showHomeScreenshot"].exists)
        app.buttons["Done"].tap()
        XCTAssertFalse(app.buttons["Show selected background"].exists)
    }
    func testSaveCustomLayoutAndDecoration() {
        let app = launch(["--uitesting", "--photo-fixture"])
        XCTAssertTrue(app.buttons["Selection actions"].waitForExistence(timeout: 4))
        app.buttons["Selection actions"].tap()
        app.buttons["Decorate"].tap()
        XCTAssertTrue(app.navigationBars["Photo decorations"].waitForExistence(timeout: 3))
        app.buttons["Striped tape"].tap()
        attach(app, "Photo decoration examples")
        app.swipeUp()
        app.buttons["Wax seal"].tap()
        app.buttons["Done"].tap()
        XCTAssertTrue(app.navigationBars["Photo decorations"].waitForNonExistence(timeout: 4))
        canvasMenu(app, "Templates…")
        app.buttons["Save layout as template"].tap()
        let templateName = "Weekend " + UUID().uuidString.prefix(6)
        let alert = app.alerts["Save layout as template"]
        alert.textFields.firstMatch.tap(); alert.textFields.firstMatch.typeText(templateName)
        alert.buttons["Save"].tap()
        app.buttons["collection-Clean grids"].swipeLeft()
        let custom = app.buttons["collection-My templates"]
        XCTAssertTrue(custom.waitForExistence(timeout: 3)); custom.tap()
        XCTAssertTrue(app.staticTexts[templateName].waitForExistence(timeout: 3))
        app.staticTexts[templateName].tap()
        app.buttons["Replace layout"].tap()
        XCTAssertTrue(app.buttons["Photo layer"].waitForExistence(timeout: 3), "The existing photo fills the saved frame")
        XCTAssertTrue(app.buttons["Undo"].isEnabled)
    }

    // MARK: Background, canvas size, and export

    func testWallpaperCollection() {
        let app = launch()
        canvasMenu(app, "Canvas size…")
        app.buttons["Canvas, Portrait"].tap()
        app.buttons["Device wallpaper"].tap()
        app.buttons["Done"].tap()
        canvasMenu(app, "Templates…")
        app.buttons["collection-Clean grids"].swipeLeft()
        app.buttons["collection-iPhone wallpaper"].tap()
        XCTAssertTrue(app.staticTexts["Made for your lock screen"].waitForExistence(timeout: 3))
        app.swipeUp()
        XCTAssertTrue(app.buttons["template-wallpaper-focus"].waitForExistence(timeout: 3))
        attach(app, "iPhone wallpaper templates")
        app.buttons["template-wallpaper-focus"].tap()
        app.buttons["Use template"].tap()
        canvasMenu(app, "Canvas size…")
        XCTAssertTrue(app.textFields["wallpaperWidth"].waitForExistence(timeout: 3))
    }
    func testCreateAndEditText() {
        let app = launch()
        addContent(app, "Add text")
        let field = app.textFields["layerText"]
        let textView = app.textViews["layerText"]
        let editor = field.waitForExistence(timeout: 2) ? field : textView
        XCTAssertTrue(editor.waitForExistence(timeout: 3))
        editor.tap()
        XCTAssertFalse(app.buttons["Add"].isEnabled)
        editor.typeText("Summer memories")
        app.buttons["Add"].tap()
        XCTAssertTrue(app.buttons["Summer memories"].waitForExistence(timeout: 4))
        let resize = element(app, label: "Resize selected layer")
        let rotate = element(app, label: "Rotate selected layer")
        XCTAssertLessThanOrEqual(rotate.frame.maxY, resize.frame.minY)
        attach(app, "Selected caption")
        let caption = app.buttons["Summer memories"]
        let initial = caption.value as? String
        let handle = resize.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        handle.press(forDuration: 0.2, thenDragTo: handle.withOffset(CGVector(dx: 24, dy: 0)))
        XCTAssertNotEqual(caption.value as? String, initial)
        XCTAssertEqual(position(caption.value), position(initial))
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Summer memories")).firstMatch.waitForExistence(timeout: 3))
        app.buttons["Backgrounds"].tap()
        XCTAssertTrue(app.navigationBars["Backgrounds"].waitForExistence(timeout: 3))
        app.buttons["Color"].tap()
        app.buttons["Apply"].tap()
        app.buttons["Export collage"].tap()
        XCTAssertTrue(app.buttons["Share image"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Save to Photos"].exists)
    }
    func testCanvasSizeChangesAndUndoes() {
        let app = launch()
        canvasMenu(app, "Canvas size…")
        app.buttons["Canvas, Portrait"].tap()
        app.buttons["Device wallpaper"].tap()
        let width = app.textFields["wallpaperWidth"]
        XCTAssertTrue(width.waitForExistence(timeout: 4))
        let height = app.textFields["wallpaperHeight"]
        let originalWidth = width.value as? String
        let originalHeight = height.value as? String
        app.buttons["Swap portrait / landscape"].tap()
        XCTAssertEqual(width.value as? String, originalHeight)
        XCTAssertEqual(height.value as? String, originalWidth)
        app.buttons["Use this device’s screen"].tap()
        XCTAssertEqual(width.value as? String, originalWidth)
        attach(app, "Canvas size in Background panel")
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["Undo"].isEnabled)
        undoEverything(app)
        canvasMenu(app, "Canvas size…")
        XCTAssertTrue(app.buttons["Canvas, Portrait"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.textFields["wallpaperWidth"].exists)
    }
    func testWallpaperCollectionsAndSelection() {
        let app = launch()
        app.buttons["Backgrounds"].tap()
        app.buttons["Designs"].tap()
        app.buttons["wallpaperCollection-Halloween"].tap()
        let pumpkin = app.buttons["Pumpkin Patch"]
        for _ in 0..<3 where !pumpkin.isHittable { app.swipeUp() }
        XCTAssertTrue(pumpkin.isHittable)
        pumpkin.tap()
        attach(app, "Halloween wallpaper gallery")
        app.buttons["Apply"].tap()
        app.buttons["Backgrounds"].tap()
        XCTAssertTrue(app.buttons["wallpaperCollection-Halloween"].waitForExistence(timeout: 3))
        attach(app, "Selected wallpaper preview")
    }

    func testPaperTextureOnlyForSolidColors() {
        let app = launch()
        app.buttons["Backgrounds"].tap()
        XCTAssertTrue(app.navigationBars["Backgrounds"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["Canvas, Portrait"].exists)
        XCTAssertFalse(app.textFields["wallpaperWidth"].exists)
        app.buttons["Gradient"].tap()
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Paper texture")).firstMatch.exists)
        app.buttons["Color"].tap()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Paper texture")).firstMatch.waitForExistence(timeout: 3))
    }

    // MARK: Layer editor

    func testPhotoPreviewStaysVisibleAcrossSettings() {
        let app = launch(["--uitesting", "--photo-fixture"])
        openEditor(app, app.buttons["Photo layer"])
        let preview = app.otherElements["pinnedPreview"]
        XCTAssertTrue(preview.waitForExistence(timeout: 4))
        func assertPreviewVisible(file: StaticString = #filePath, line: UInt = #line) {
            XCTAssertGreaterThan(preview.frame.height, 50, file: file, line: line)
            XCTAssertGreaterThanOrEqual(preview.frame.minY, app.navigationBars["Edit layer"].frame.maxY - 1, file: file, line: line)
            XCTAssertLessThanOrEqual(preview.frame.maxY, app.buttons["inspectorLayout"].frame.minY + 1, file: file, line: line)
        }
        assertPreviewVisible()
        let normalHeight = preview.frame.height
        XCTAssertGreaterThan(normalHeight, app.frame.height * 0.25)
        attach(app, "ItemPreview")
        app.buttons["Expand preview"].tap()
        XCTAssertTrue(app.buttons["Restore controls"].waitForExistence(timeout: 3))
        XCTAssertGreaterThan(preview.frame.height, normalHeight * 1.5)
        app.segmentedControls.buttons["Collage"].tap()
        attach(app, "ExpandedCollage")
        app.buttons["Restore controls"].tap()
        app.buttons["inspectorLayout"].tap()
        app.sliders["Photo size"].adjust(toNormalizedSliderPosition: 0.5)
        app.collectionViews.firstMatch.swipeUp()
        assertPreviewVisible()
        app.buttons["inspectorFrame"].tap()
        app.collectionViews.firstMatch.swipeUp()
        app.sliders["Thickness"].adjust(toNormalizedSliderPosition: 0.8)
        assertPreviewVisible()
        app.buttons["inspectorCrop"].tap()
        app.sliders["Photo zoom"].adjust(toNormalizedSliderPosition: 0.4)
        assertPreviewVisible()
        app.buttons["inspectorArrange"].tap()
        app.buttons["Bring to front"].tap()
        assertPreviewVisible()
        app.buttons["inspectorFrame"].tap()
        attach(app, "Pinned preview")
    }
    func testSelectedPhotoArrangementAndBorderStyles() {
        let app = launch(["--uitesting", "--photo-fixture"])
        XCTAssertTrue(app.buttons["Selection actions"].waitForExistence(timeout: 4))
        app.buttons["Selection actions"].tap()
        app.buttons["quickBringToFront"].tap()
        app.buttons["Selection actions"].tap()
        app.buttons["quickSendToBack"].tap()
        openEditor(app, app.buttons["Photo layer"])
        app.buttons["inspectorFrame"].tap()
        app.buttons["frame-Dashed"].tap()
        app.buttons["frame-Walnut"].tap()
        attach(app, "Walnut picture frame")
        XCTAssertTrue(app.otherElements["pinnedPreview"].exists)
        app.buttons["Done"].tap()
        deleteSelection(app)
        XCTAssertFalse(app.buttons["Selection actions"].exists)
    }
    func testNewTemplateCollectionsAndCaptionEditing() {
        let app = launch()
        canvasMenu(app, "Templates…")
        app.buttons["collection-Scrapbook"].tap()
        XCTAssertTrue(app.buttons["template-washi-weekend"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["template-heirloom"].exists)
        attach(app, "Scrapbook collection")
        app.buttons["collection-Clean grids"].tap()
        XCTAssertTrue(app.buttons["template-center-note"].waitForExistence(timeout: 3))
        attach(app, "Clean grid collection")
        app.buttons["template-center-note"].tap()
        app.buttons["Use template"].tap()
        openEditor(app, app.buttons["our story"])
        XCTAssertTrue(app.textFields["layerText"].waitForExistence(timeout: 3))
        app.textFields["layerText"].tap(); app.textFields["layerText"].typeText(" together")
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "together")).firstMatch.waitForExistence(timeout: 3))
    }
    func testQuoteAndVerseReferenceEditing() {
        let app = launch()
        addContent(app, "Add text")
        app.typeText("Summer memories")
        app.buttons["textKind"].tap()
        app.buttons["Quote"].tap()
        let reference = app.textFields["textReference"]
        XCTAssertTrue(reference.waitForExistence(timeout: 3))
        reference.tap(); reference.typeText("My author")
        app.buttons["fontPicker"].tap()
        XCTAssertTrue(app.navigationBars["Fonts"].waitForExistence(timeout: 3))
        attach(app, "Font examples")
        app.buttons["Georgia"].tap()
        app.buttons["Add"].tap()
        let layer = app.buttons["Summer memories"]
        openEditor(app, layer)
        XCTAssertEqual(app.textFields["textReference"].value as? String, "My author")
        app.buttons["textKind"].tap()
        app.buttons["Verse"].tap()
        XCTAssertEqual(app.textFields["textReference"].value as? String, "My author")
        attach(app, "Verse and reference editor")
        app.buttons["cancelLayerEdits"].tap()
        openEditor(app, layer)
        XCTAssertTrue(app.buttons["textKind"].label.contains("Quote"))
        app.buttons["cancelLayerEdits"].tap()
    }


    func testObjectSelectionGroupingAndInspectorPreview() {
        let app = launch()
        for name in ["Circle", "Star"] {
            addContent(app, "Add stickers")
            app.buttons["insert-" + name].tap()
        }
        canvasMenu(app, "Select objects…")
        app.buttons["Select all"].tap()
        XCTAssertTrue(app.buttons["Group selected"].isEnabled)
        app.buttons["Group selected"].tap()
        attach(app, "Object selection and grouping")
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["Star"].waitForExistence(timeout: 3))
        addContent(app, "Add text")
        XCTAssertTrue(app.buttons["Hide previews"].waitForExistence(timeout: 3))
        app.buttons["Hide previews"].tap()
        XCTAssertFalse(element(app, label: "Zoomed preview of selected layer").exists)
        app.buttons["Show previews"].tap()
        XCTAssertTrue(element(app, label: "Zoomed preview of selected layer").exists)
        app.buttons["Cancel"].tap()
    }
    func testTemplateSearchAndFavorite() {
        let app = launch()
        app.buttons["Templates"].tap()
        let search = app.textFields["templateSearch"]
        XCTAssertTrue(search.waitForExistence(timeout: 3)); search.tap(); search.typeText("Quiet Focus")
        app.swipeDown()
        XCTAssertTrue(app.buttons["template-wallpaper-focus"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["template-wallpaper-pair"].exists)
        app.buttons["Favorite Quiet Focus"].tap()
        app.buttons["Show favorites"].tap()
        XCTAssertTrue(app.buttons["template-wallpaper-focus"].exists)
        attach(app, "Template search and favorites")
        app.buttons["Favorite Quiet Focus"].tap()
    }
    func testRecentlyDeletedRestoresProject() {
        let app = launch([])
        let name = "Restore " + UUID().uuidString.prefix(6)
        app.buttons["New project"].tap()
        app.buttons["Continue"].tap()
        app.textFields["Untitled project"].tap(); app.textFields["Untitled project"].typeText(name)
        app.buttons["Blank canvas"].tap()
        XCTAssertTrue(app.buttons["Projects"].waitForExistence(timeout: 5)); app.buttons["Projects"].tap()
        XCTAssertTrue(app.buttons["Actions for " + name].waitForExistence(timeout: 5))
        app.buttons["Actions for " + name].tap(); app.buttons["Delete project"].tap(); app.alerts.buttons["Delete"].tap()
        XCTAssertTrue(app.staticTexts[name].waitForNonExistence(timeout: 5))
        app.buttons["Project library options"].tap()
        app.buttons["Recently Deleted"].tap()
        let row = app.cells.containing(.staticText, identifier: name).firstMatch
        for _ in 0..<12 {
            if row.exists && row.isHittable { break }
            app.collectionViews.firstMatch.swipeUp()
        }
        XCTAssertTrue(row.exists); row.buttons["Restore"].tap()
        app.buttons["Done"].tap()
        XCTAssertTrue(app.staticTexts[name].waitForExistence(timeout: 5))
    }

    func testLandscapeInspectorAndFullScreen() {
        XCUIDevice.shared.orientation = .portrait
        let app = launch(["--uitesting", "--photo-fixture"])
        XCTAssertTrue(app.buttons["Photo layer"].waitForExistence(timeout: 5))
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        let photo = app.buttons["Photo layer"]
        XCTAssertTrue(photo.waitForExistence(timeout: 5))
        openEditor(app, photo)
        XCTAssertTrue(element(app, label: "Zoomed preview of selected layer").exists)
        attach(app, "Landscape layer inspector")
        app.buttons["Done"].tap()
        app.buttons["Full screen canvas"].tap()
        let canvasMenu = app.buttons["Canvas settings"]
        XCTAssertTrue(canvasMenu.exists)
        XCTAssertLessThanOrEqual(canvasMenu.frame.maxX, app.frame.maxX)
        XCTAssertGreaterThanOrEqual(app.buttons["Exit full screen"].frame.minX, app.frame.minX)
        attach(app, "Landscape fullscreen margins")
    }
}
