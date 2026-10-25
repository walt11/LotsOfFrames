import XCTest

final class LotsOfFramesUITests: XCTestCase {
    func testWallpaperKeyboardCanBeDismissed() {
        continueAfterFailure = false
        let app = XCUIApplication(); app.launchArguments = []; app.launch()
        app.buttons["New project"].tap()
        app.buttons["Format, Portrait"].tap()
        app.buttons["Device wallpaper"].tap()
        for field in ["wallpaperWidth", "wallpaperHeight"] {
            app.textFields[field].tap()
            XCTAssertTrue(app.buttons["dismissDimensionKeyboard"].waitForExistence(timeout: 4))
            app.buttons["dismissDimensionKeyboard"].tap()
            XCTAssertFalse(app.keyboards.firstMatch.exists)
        }
    }
    func testProjectSelectionDeletionAndCancel() {
        continueAfterFailure = false
        let app = XCUIApplication(); app.launchArguments = []; app.launch()
        let names = ["Delete check " + UUID().uuidString.prefix(6), "Keep check " + UUID().uuidString.prefix(6)]
        for name in names {
            app.buttons["New project"].tap()
            app.textFields["Untitled project"].tap()
            app.textFields["Untitled project"].typeText(name)
            app.buttons["Blank canvas"].tap()
            XCTAssertTrue(app.buttons["Projects"].waitForExistence(timeout: 5))
            app.buttons["Projects"].tap()
            XCTAssertTrue(app.staticTexts["Your projects"].waitForExistence(timeout: 5))
        }
        app.staticTexts[names[0]].press(forDuration: 1)
        app.buttons["Select"].tap()
        app.buttons["Delete (1)"].tap()
        app.alerts.buttons["Cancel"].tap()
        XCTAssertTrue(app.staticTexts[names[0]].exists)
        app.buttons["Delete (1)"].tap()
        app.alerts.buttons["Delete"].tap()
        XCTAssertTrue(app.staticTexts["Your projects"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts[names[0]].exists)
        XCTAssertTrue(app.staticTexts[names[1]].exists)
    }
    func testProjectsCreateAndReopen() {
        continueAfterFailure = false
        let app = XCUIApplication(); app.launchArguments = []; app.launch()
        XCTAssertTrue(app.buttons["New project"].waitForExistence(timeout: 5))
        app.buttons["New project"].tap()
        let name = "Project UI check"
        app.textFields["Untitled project"].tap()
        app.textFields["Untitled project"].typeText(name)
        app.buttons["Blank canvas"].tap()
        XCTAssertTrue(app.buttons["Projects"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Edit selection"].exists)
        app.buttons["Add text"].tap()
        XCTAssertTrue(app.buttons["Done"].waitForExistence(timeout: 3))
        app.buttons["Done"].tap()
        app.buttons["Projects"].tap()
        XCTAssertTrue(app.staticTexts[name].waitForExistence(timeout: 5))
        app.terminate(); app.launch()
        app.staticTexts[name].firstMatch.tap()
        XCTAssertTrue(app.buttons["Your words here"].waitForExistence(timeout: 5))
        let attachment = XCTAttachment(screenshot: app.screenshot()); attachment.lifetime = .keepAlways; add(attachment)
    }
    func testFramePreviewCancelAndFullScreen() {
        continueAfterFailure = false
        let app = XCUIApplication(); app.launchArguments = ["--uitesting", "--photo-fixture"]; app.launch()
        let original = app.buttons["Photo layer"].value as? String
        app.buttons["Edit selection"].tap()
        XCTAssertTrue(app.buttons["frame-None"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.descendants(matching: .any)["selectedLayerDetail"].exists)
        XCTAssertTrue(app.staticTexts["Collage"].exists)
        XCTAssertFalse(app.buttons["frameStyle"].exists)
        XCTAssertLessThan(app.buttons["inspectorFrame"].frame.minX, app.buttons["inspectorLayout"].frame.minX)
        app.buttons["frame-None"].tap()
        app.buttons["inspectorLayout"].tap()
        app.sliders["Photo size"].adjust(toNormalizedSliderPosition: 0.8)
        app.buttons["cancelLayerEdits"].tap()
        XCTAssertEqual(app.buttons["Photo layer"].value as? String, original)
        app.buttons["Edit selection"].tap()
        XCTAssertTrue(app.buttons["frame-Solid"].isSelected)
        app.buttons["frame-None"].tap()
        app.buttons["Done"].tap()
        app.buttons["Edit selection"].tap()
        XCTAssertTrue(app.buttons["frame-None"].isSelected)
        app.buttons["cancelLayerEdits"].tap()
        let before = app.buttons["Photo layer"].frame.width
        app.buttons["Full screen canvas"].tap()
        XCTAssertFalse(app.buttons["Add photos"].exists)
        XCTAssertGreaterThan(app.buttons["Photo layer"].frame.width, before)
        let photo = app.buttons["Photo layer"]
        let start = photo.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 25, dy: 30)))
        XCTAssertNotEqual(photo.value as? String, original)
        let fullScreenPreview = XCTAttachment(screenshot: app.screenshot()); fullScreenPreview.name = "Full screen canvas"; fullScreenPreview.lifetime = .keepAlways; add(fullScreenPreview)
        app.buttons["Exit full screen"].tap()
        XCTAssertTrue(app.buttons["Add photos"].exists)
        app.buttons["Edit selection"].tap()
        let framePreview = XCTAttachment(screenshot: app.screenshot()); framePreview.name = "Frame previews and Cancel"; framePreview.lifetime = .keepAlways; add(framePreview)
        app.buttons["inspectorArrange"].tap()
        app.buttons["Delete layer"].tap()
        XCTAssertTrue(app.staticTexts["Layer removed"].exists)
        app.buttons["cancelLayerEdits"].tap()
        XCTAssertTrue(app.buttons["Photo layer"].exists)
        app.buttons["Add text"].tap()
        XCTAssertTrue(app.textFields["layerText"].waitForExistence(timeout: 3))
        app.buttons["cancelLayerEdits"].tap()
        XCTAssertFalse(app.buttons["Your words here"].exists)
    }
    func testDirectManipulationAndUndo() {
        continueAfterFailure = false
        let app = XCUIApplication(); app.launchArguments = ["--uitesting", "--photo-fixture"]; app.launch()
        let photo = app.buttons["Photo layer"]
        XCTAssertTrue(photo.waitForExistence(timeout: 5))
        let original = photo.value as? String
        let resize = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Resize selected layer")).firstMatch
        XCTAssertTrue(resize.exists)
        let start = resize.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 35, dy: 25)))
        XCTAssertNotEqual(photo.value as? String, original)
        XCTAssertEqual((photo.value as? String)?.components(separatedBy: ";").first, original?.components(separatedBy: ";").first, "Resizing must not move the photo")
        app.buttons["Undo"].tap()
        XCTAssertEqual(photo.value as? String, original)
        app.buttons["Redo"].tap()
        XCTAssertNotEqual(photo.value as? String, original)
        let beforeMove = photo.value as? String
        let center = photo.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        center.press(forDuration: 0.1, thenDragTo: center.withOffset(CGVector(dx: -25, dy: 30)))
        XCTAssertNotEqual(photo.value as? String, beforeMove)
        let beforeRotate = photo.value as? String
        let rotate = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Rotate selected layer")).firstMatch
        let rotationStart = rotate.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        rotationStart.press(forDuration: 0.1, thenDragTo: rotationStart.withOffset(CGVector(dx: 15, dy: 35)))
        XCTAssertNotEqual((photo.value as? String)?.components(separatedBy: ";").last, beforeRotate?.components(separatedBy: ";").last, "The rotation handle must change the angle")
        XCTAssertEqual((photo.value as? String)?.components(separatedBy: ";").first, beforeRotate?.components(separatedBy: ";").first, "Rotation must not move the photo")
        app.buttons["Undo"].tap()
        XCTAssertEqual(photo.value as? String, beforeRotate)
        photo.doubleTap()
        XCTAssertTrue(app.buttons["inspectorCrop"].waitForExistence(timeout: 3))
        app.buttons["Done"].tap()
        app.buttons["Selection actions"].tap()
        app.buttons["Duplicate"].tap()
        XCTAssertEqual(app.buttons.matching(identifier: "Photo layer").count, 2)
        app.buttons["quickDelete"].tap()
        XCTAssertEqual(app.buttons.matching(identifier: "Photo layer").count, 1)
        app.buttons["Undo"].tap()
        XCTAssertEqual(app.buttons.matching(identifier: "Photo layer").count, 2)
        let preview = XCTAttachment(screenshot: app.screenshot()); preview.name = "Direct manipulation editor"; preview.lifetime = .keepAlways; add(preview)
    }
    func testDeleteConvertedTemplateTextAndResetCanvas() {
        let app = XCUIApplication(); app.launchArguments = ["--uitesting"]; app.launch()
        app.buttons["More tools"].tap()
        app.buttons["Templates"].tap()
        app.buttons["collection-Clean grids"].tap()
        app.buttons["template-center-note"].tap()
        app.buttons["More tools"].tap()
        app.buttons["Templates"].tap()
        app.buttons["Convert to freeform"].tap()
        let confirm = app.buttons["Convert to freeform"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 3))
        confirm.tap()
        XCTAssertTrue(app.buttons["our story"].waitForExistence(timeout: 3))
        app.buttons["our story"].tap()
        XCTAssertTrue(app.buttons["quickDelete"].waitForExistence(timeout: 3))
        app.buttons["quickDelete"].tap()
        XCTAssertFalse(app.buttons["our story"].exists)
        app.buttons["Add text"].tap()
        app.buttons["deleteTextBox"].tap()
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["Your words here"].waitForNonExistence(timeout: 3))
        app.buttons["Add text"].tap()
        app.buttons["Done"].tap()
        app.buttons["More tools"].tap()
        app.buttons["Blank slate"].tap()
        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["Your words here"].exists)
        app.buttons["More tools"].tap()
        app.buttons["Blank slate"].tap()
        app.buttons["Reset canvas"].tap()
        XCTAssertFalse(app.buttons["Your words here"].exists)
        XCTAssertFalse(app.buttons["Edit selection"].exists)
    }
    func testInsertAndEditObjects() {
        let app = XCUIApplication(); app.launchArguments = ["--uitesting"]; app.launch()
        app.buttons["Add objects"].tap()
        XCTAssertTrue(app.buttons["insert-Heart"].waitForExistence(timeout: 3))
        app.buttons["insert-Heart"].tap()
        XCTAssertTrue(app.buttons["Heart"].waitForExistence(timeout: 3))
        let heart = app.buttons["Heart"]
        let originalPosition = heart.value as? String
        let center = heart.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        center.press(forDuration: 0.1, thenDragTo: center.withOffset(CGVector(dx: 35, dy: -20)))
        XCTAssertNotEqual(heart.value as? String, originalPosition)
        app.sliders["Selected layer size"].adjust(toNormalizedSliderPosition: 0.3)
        app.buttons["Edit selection"].tap()
        XCTAssertTrue(app.buttons["inspectorObject"].waitForExistence(timeout: 3))
        app.switches["Outline only"].tap()
        app.buttons["inspectorLayout"].tap()
        XCTAssertTrue(app.sliders["Object size"].exists)
        app.buttons["Done"].tap()
        app.buttons["Add objects"].tap()
        app.buttons["Emojis"].tap()
        app.buttons["Add 😊"].tap()
        XCTAssertTrue(app.buttons["Emoji"].waitForExistence(timeout: 3))
        app.buttons["Add objects"].tap()
        app.buttons["Decorations"].tap()
        app.buttons["insert-Tape strip"].tap()
        XCTAssertTrue(app.buttons["Tape strip"].waitForExistence(timeout: 3))
        let preview = XCTAttachment(screenshot: app.screenshot()); preview.name = "Objects on canvas"; preview.lifetime = .keepAlways; add(preview)
        app.buttons["quickDelete"].tap()
        XCTAssertFalse(app.buttons["Tape strip"].exists)
        XCTAssertTrue(app.buttons["Heart"].exists)
        XCTAssertTrue(app.buttons["Emoji"].exists)
    }
    func testHomeScreenshotToggle() {
        let app = XCUIApplication(); app.launchArguments = ["--uitesting","--home-guide-fixture"]; app.launch()
        app.buttons["Show selected background"].tap()
        XCTAssertTrue(app.buttons["Show Home Screen screenshot"].exists)
        app.buttons["Show Home Screen screenshot"].tap()
        app.buttons["More tools"].tap()
        app.buttons["Home Screen"].tap()
        XCTAssertTrue(app.buttons["Choose Home Screen screenshot"].waitForExistence(timeout:3))
        XCTAssertTrue(app.switches["showHomeScreenshot"].exists)
        app.buttons["Remove screenshot"].tap()
        XCTAssertFalse(app.switches["showHomeScreenshot"].exists)
        app.buttons["Done"].tap()
        XCTAssertFalse(app.buttons["Show selected background"].exists)
    }
    func testSaveCustomLayoutAndFreeformDecoration() {
        let app = XCUIApplication(); app.launchArguments = ["--uitesting", "--photo-fixture"]; app.launch()
        app.buttons["Decorate"].tap()
        app.buttons["Tape"].tap()
        app.buttons["More tools"].tap()
        app.buttons["Templates"].tap()
        app.buttons["Save layout as template"].tap()
        let alert = app.alerts["Save layout as template"]
        alert.textFields.firstMatch.tap(); alert.textFields.firstMatch.typeText("My weekend")
        alert.buttons["Save"].tap()
        let custom = app.buttons["collection-My templates"]
        app.buttons["collection-Clean grids"].swipeLeft()
        XCTAssertTrue(custom.waitForExistence(timeout: 3)); custom.tap()
        XCTAssertTrue(app.staticTexts["My weekend"].waitForExistence(timeout: 3))
        app.staticTexts["My weekend"].tap()
        app.buttons["Use template"].tap()
        XCTAssertTrue(app.buttons["Templates"].waitForExistence(timeout: 3))
        app.buttons["More tools"].tap()
        app.buttons["Templates"].tap()
        XCTAssertTrue(app.buttons["Convert to freeform"].waitForExistence(timeout: 3))
    }
    func testWallpaperCollection() {
        let app = XCUIApplication(); app.launchArguments = ["--uitesting"]; app.launch()
        app.buttons["More tools"].tap()
        app.buttons["Templates"].tap()
        app.buttons["collection-Clean grids"].swipeLeft()
        app.buttons["collection-iPhone wallpaper"].tap()
        XCTAssertTrue(app.textFields["wallpaperWidth"].waitForExistence(timeout: 3))
        app.swipeUp()
        XCTAssertTrue(app.buttons["template-wallpaper-focus"].waitForExistence(timeout: 3))
        let screenshot = XCTAttachment(screenshot: app.screenshot()); screenshot.name = "iPhone wallpaper templates"; screenshot.lifetime = .keepAlways; add(screenshot)
        app.buttons["template-wallpaper-focus"].tap()
        app.buttons["More tools"].tap()
        app.buttons["Background"].tap()
        app.swipeUp()
        XCTAssertTrue(app.textFields["wallpaperWidth"].waitForExistence(timeout: 3))
    }
    func testCreateAndEditText() {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting"]
        app.launch()
        app.buttons["Add text"].tap()
        let field = app.textFields["layerText"]
        let textView = app.textViews["layerText"]
        let editor = field.waitForExistence(timeout: 2) ? field : textView
        XCTAssertTrue(editor.waitForExistence(timeout: 3))
        editor.tap()
        editor.typeText(" — Summer memories")
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["Edit selection"].waitForExistence(timeout: 3))
        app.buttons["More tools"].tap()
        app.buttons["Background"].tap()
        XCTAssertTrue(app.navigationBars["Set the scene"].waitForExistence(timeout: 3))
        app.buttons["Color"].tap()
        app.buttons["Done"].tap()
        app.buttons["Export collage"].tap()
        XCTAssertTrue(app.buttons["Share image"].waitForExistence(timeout: 3))
    }
    func testWallpaperFormatAndDimensions() {
        let app = XCUIApplication(); app.launchArguments = ["--uitesting"]; app.launch()
        app.buttons["Canvas size"].tap()
        app.buttons["Device wallpaper"].tap()
        app.buttons["Canvas size"].tap()
        app.buttons["Wallpaper dimensions…"].tap()
        app.swipeUp()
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
    }

    func testPhotoPreviewStaysVisibleAcrossSettings() {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting", "--photo-fixture"]
        app.launch()
        app.buttons["Edit selection"].tap()
        let preview = app.otherElements["pinnedPreview"]
        XCTAssertTrue(preview.waitForExistence(timeout: 4))
        func assertPreviewVisible(file: StaticString = #filePath, line: UInt = #line) {
            XCTAssertGreaterThan(preview.frame.height, 50, file: file, line: line)
            XCTAssertGreaterThanOrEqual(preview.frame.minY, app.navigationBars["Edit layer"].frame.maxY - 1, file: file, line: line)
            XCTAssertLessThanOrEqual(preview.frame.maxY, app.buttons["inspectorLayout"].frame.minY + 1, file: file, line: line)
        }
        assertPreviewVisible()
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
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.lifetime = .keepAlways; add(attachment)
    }

    func testSelectedPhotoArrangementAndBorderStyles() {
        let app = XCUIApplication(); app.launchArguments = ["--uitesting", "--photo-fixture"]; app.launch()
        XCTAssertTrue(app.buttons["Selection actions"].waitForExistence(timeout: 4))
        app.buttons["Selection actions"].tap()
        app.buttons["quickBringToFront"].tap()
        app.buttons["Selection actions"].tap()
        app.buttons["quickSendToBack"].tap()
        app.buttons["Edit selection"].tap()
        app.buttons["inspectorFrame"].tap()
        app.buttons["frame-Dashed"].tap()
        app.buttons["frame-Walnut"].tap()
        let framePreview = XCTAttachment(screenshot: app.screenshot())
        framePreview.name = "Walnut picture frame"
        framePreview.lifetime = .keepAlways
        add(framePreview)
        XCTAssertTrue(app.otherElements["pinnedPreview"].exists)
        app.buttons["Done"].tap()
        app.buttons["quickDelete"].tap()
        XCTAssertFalse(app.buttons["quickBringToFront"].exists)
    }

    func testTemplatesOfferLockedFramesAndColorControls() {
        let app = XCUIApplication(); app.launchArguments = ["--uitesting"]; app.launch()
        app.buttons["More tools"].tap()
        app.buttons["Templates"].tap()
        XCTAssertTrue(app.buttons["template-heirloom"].waitForExistence(timeout: 4))
        let gallery = XCTAttachment(screenshot: app.screenshot()); gallery.name = "Template gallery"; gallery.lifetime = .keepAlways; add(gallery)
        app.buttons["template-heirloom"].tap()
        let frame = app.buttons["Empty photo frame"].firstMatch
        XCTAssertTrue(frame.waitForExistence(timeout: 3))
        let position = frame.frame
        let start = frame.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 45, dy: 35)))
        if app.navigationBars["Edit layer"].exists { app.buttons["Done"].tap() }
        XCTAssertEqual(frame.frame.midX, position.midX, accuracy: 1)
        XCTAssertEqual(frame.frame.midY, position.midY, accuracy: 1)
        frame.tap()
        XCTAssertTrue(app.descendants(matching: .any)["replacePhoto"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["inspectorLayout"].exists)
        XCTAssertFalse(app.buttons["inspectorArrange"].exists)
        XCTAssertTrue(app.staticTexts["Fixed frame"].exists)
        app.buttons["Done"].tap()
        app.buttons["Export collage"].tap(); app.buttons["Share image"].tap()
        XCTAssertTrue(app.alerts["LotsOfFrames"].waitForExistence(timeout: 3))
        app.alerts.buttons["OK"].tap()
        app.buttons["More tools"].tap()
        app.buttons["Templates"].tap()
        XCTAssertTrue(app.buttons["Convert to freeform"].waitForExistence(timeout: 3))
    }

    func testNewTemplateCollectionsAndCaptionEditing() {
        let app = XCUIApplication(); app.launchArguments = ["--uitesting"]; app.launch()
        app.buttons["More tools"].tap()
        app.buttons["Templates"].tap()
        app.buttons["collection-Scrapbook"].tap()
        XCTAssertTrue(app.buttons["template-washi-weekend"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["template-heirloom"].exists)
        let scrapbook = XCTAttachment(screenshot: app.screenshot()); scrapbook.name = "Scrapbook collection"; scrapbook.lifetime = .keepAlways; add(scrapbook)
        app.buttons["collection-Clean grids"].tap()
        XCTAssertTrue(app.buttons["template-center-note"].waitForExistence(timeout: 3))
        let clean = XCTAttachment(screenshot: app.screenshot()); clean.name = "Clean grid collection"; clean.lifetime = .keepAlways; add(clean)
        app.buttons["template-center-note"].tap()
        app.buttons["our story"].tap()
        app.buttons["Edit selection"].tap()
        XCTAssertTrue(app.textFields["layerText"].waitForExistence(timeout: 3))
        app.textFields["layerText"].tap(); app.textFields["layerText"].typeText(" together")
        app.buttons["Done"].tap()
    }

}
