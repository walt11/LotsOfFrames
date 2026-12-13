# LotsOfFrames

A native SwiftUI collage studio for iPhone and iPad, requiring iOS 17 or later. Open `LotsOfFrames.xcodeproj` and choose the LotsOfFrames scheme. `project.yml` is the XcodeGen source; the generated project is included.

## Projects and recovery

The app opens to a searchable project library. New project is a two-step flow: choose Square, Portrait, Story, Landscape, or Device wallpaper, then name the project and start blank or preview a template. Templates adapt to the canvas destination chosen in setup. Wallpaper dimensions can use the current screen or another device's resolution.

Projects save automatically on this device. The card's actions menu or long press provides Select, Rename, Duplicate, Export project backup, and Delete. Backups are self-contained JSON files with the layout and original photos; use Library options → Import backup to restore one as a new project. Backups can be stored in Files or shared through the system sheet.

Deleted projects move to Library options → Recently Deleted. Restore them there, or explicitly delete them permanently. Original templates are unaffected. A damaged old single-draft file does not prevent loading healthy projects and is retained for recovery.

## Canvas and editing

The canvas-first editor has four destinations: Add, Backgrounds, Templates, and Arrange. Add offers Photos, Text, and Stickers. A compact selection strip provides size, precise positioning, a pencil for editing, and actions for ordering, duplication, and deletion. Deselect returns to the unobstructed canvas. The top bar shows the project name and Export; Back returns to Projects. Undo/redo, grid, screenshot visibility, canvas settings, and fullscreen live together in the canvas tool strip. Canvas settings contains size, screenshot guides, and Blank slate. Guides never appear in exports.

Import any number of photos through the Apple Photos picker. Original image bytes, resolution, and transparency are retained. Display copies are downsampled and cached. Choose one of 97 recolorable built-in designs, a solid color, two-color gradient, textured paper, or a background photo; background photos have zoom and positioning controls in Backgrounds.

Tap an object to select it. Drag to move, pinch to resize, and twist to rotate. Corner handles and the pencil offer direct control. The Size/Width slider and expandable Horizontal/Vertical sliders provide precise positioning. Fullscreen keeps a margin around the canvas and a scrollable toolbar for narrow formats.

Long-press the canvas or choose Arrange to access covered objects, select multiple items, group/ungroup them, align edges or centers, and distribute equal spacing. Selected objects move and resize together; grouping preserves that relationship after the selection changes.

Edit layer shows a dimmed composition and an upright detail preview. Hide previews to free space for settings. Done applies changes to the edited layer while preserving unrelated imports; Cancel discards the local edits. Done waits for a replacement photo to finish loading. Frame appears first for photos, with visual lists of all simple, picture-frame, and decorative styles. Frames, mats, and decorations are recolorable. Crop offers zoom, drag positioning, shape choices where available, and Reset crop.

Undo/Redo retain up to 30 actions. A continuous drag or slider adjustment is one action even when paused. Object undo preserves background and guide preferences. Canvas-wide actions restore only properties they changed, preserving subsequent background edits. Both undo and redo are available fullscreen.

## Text and stickers

Text boxes wrap at their chosen width. Set font, size, weight, alignment, color, line spacing, and opacity. Quote and Verse styles have a separate author/reference with its own size, color, spacing, and italic options. Fit text to box reduces the font to fit a selected box height. A warning identifies text extending outside the canvas.

Stickers include shapes, decorative symbols, a cross, tape, paper notes, and emoji with custom input. Size changes width and height together. Decorative symbols retain their natural aspect ratio; shape outlines, color, and opacity are adjustable.

## Templates

Browse decorative, scrapbook, photo-pile, clean-grid, wallpaper, and custom layouts. Search by name or collection, star favorites, and filter favorites. Save any layout—including text-only or sticker-only designs—as a template. Long-press a custom template to rename or delete it.

Saved templates retain frame geometry, grouping, colors, captions, stickers, and background colors. Photos become empty slots and background photos are excluded. Every template opens a preview before use. Applying it keeps the current canvas dimensions and preserves surplus existing photos instead of dropping them; replacing the layout can be undone. Editing a project never modifies its source template.

## Export and wallpaper alignment

Export is a dedicated screen with a clean image preview, output dimensions, PNG/JPEG selection, Share image, and Save to Photos. Standard exports are 1800 pixels wide; wallpaper exports use the configured dimensions, with a supported range of 320–6000 pixels per side. Empty frames can be omitted without deleting them from the project.

Import a screenshot through Canvas → Home Screen screenshot to align artwork around icons and widgets. The guide never appears in exports. Wallpaper alignment tips are below the canvas-size example on New project. iOS controls its final wallpaper crop and effects, so the app cannot guarantee exact placement after wallpaper setup; the tips explain checking the crop and disabling blur/effects.

## Verification

`xcodebuild test -project LotsOfFrames.xcodeproj -scheme LotsOfFrames -destination 'platform=iOS Simulator,name=iPhone 17' CODE_SIGNING_ALLOWED=NO`

Tests cover persistence, recovery, backups, image rendering, transparent imports, concurrent inspector edits, undo grouping, custom wallpaper sizing, text fitting, object grouping, and the main editor/project UI flows. Test cloud photo downloads, device permissions, and large collages on physical hardware before distribution.

The app uses the system photo picker and requests add-only Photos access when saving. It has no network service or external dependencies.

## Code organization

- `ProjectsView` and `NewProjectFlow`: project browsing and guided setup.
- `EditorView`: workspace navigation, canvas tools, and export coordination.
- `BackgroundStudio`: background browsing, colors, and photo crop controls.
- `StudioDesign`: shared typography, surfaces, controls, and colors.
- `StudioStore`: editing state, history, and autosave coordination.
- `ProjectStorage`: backward-compatible persistence, backups, and recovery.
- `Collage`: document and layer models. Existing JSON schemas and optional fields are retained.
- `CanvasView` and `LayerInspector`: rendering/manipulation and transactional item edits.
- `WallpaperDesigns`: the vector wallpaper catalog and renderer.

The redesign keeps original photo data, project identifiers, saved layouts, and export rendering compatible with existing projects. No destructive data migration is performed.
