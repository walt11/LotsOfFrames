# LotsOfFrames

A native SwiftUI collage studio for iPhone and iPad, requiring iOS 17 or later.

Open `LotsOfFrames.xcodeproj`, choose the LotsOfFrames scheme and an iOS simulator, then Run. To run on a physical device, select your development team in Signing & Capabilities.

## Editing

- Import any number of foreground photos using the Apple Photos picker. There is no fixed six-photo limit in freeform mode.
- Choose a solid color, two-color gradient, or full-bleed background photo.
- Drag photos and text freely; pinch to resize and twist with two fingers to rotate.
- The layer editor keeps a live preview fixed above tabbed controls (beside them in landscape). Crop has its own fixed interactive preview.
- Tap a layer to select it, then double-tap it (or tap its pencil handle) for precise size, position, rotation, photo borders and rounded corners, or text font, size, color and weight. Dragging snaps to the canvas center lines. Pinch or twist on empty canvas to resize or rotate the selected layer.
- Selecting a photo shows To front, To back, and Delete directly below the canvas.
- Frame styles include None, Solid, Dashed, Dotted, Double, and Instant, with adjustable thickness and color.
- Six picture-frame finishes—Natural Oak, Walnut, Antique Gold, Brushed Silver, Gallery Black, and Gallery White—add layered molding, highlights, and an inset mat. Choose a visual swatch in Frame, then adjust thickness, mat color, and corners.
- Use **Layers** to select overlapping objects. Bring layers to the front, send them to the back, or delete them.
- Choose Square, Portrait, Story, Landscape, or Device wallpaper when creating a project, and change it any time in Canvas → Background & size. Wallpaper mode uses the current device’s native pixel dimensions, accepts another device’s resolution, and offers a portrait/landscape swap. Canvas changes, templates, and Blank slate can all be undone.
- For an added photo, open the layer editor → Crop. Choose a crop shape, pinch to zoom, and drag inside the preview (or use the sliders). Reset crop restores the full original.
- Export a PNG or JPEG (choose in the Export menu) through the system share sheet or save directly to Photos. Standard export is 1800 pixels wide; the height follows the selected canvas ratio. Wallpapers export at the configured pixel dimensions (320–6000 per side). If frames are still empty you can export without them.

The app opens to Projects. Create a named project from a blank canvas or template (templates keep their own shape), reopen existing projects, and use a card’s ⋯ button or long-press to rename, duplicate, or delete it. Each project autosaves separately on this device; its photos and thumbnail are stored in a folder beside the project file. The previous single draft is migrated once into My collage, with its original file retained as a backup.

The app uses the system photo picker for imports and asks only for add-only Photos permission when saving. It has no external dependencies or network services.

## Verification

`xcodebuild test -project LotsOfFrames.xcodeproj -scheme LotsOfFrames -destination 'platform=iOS Simulator,name=iPhone 17 Pro' CODE_SIGNING_ALLOWED=NO`

Tests cover unrestricted freeform imports, editable templates and project persistence, decorative recoloring, draft serialization, movement bounds, layer ordering, image rendering, and the text/background editing interface. Cloud photo downloads and physical-device permissions should also be checked on a device before distribution.

`project.yml` is the XcodeGen source; the generated Xcode project is included, so XcodeGen is not required to open or run the app.

## Templates and decorative frames

Templates offers 53 original compositions. Use Photos to fill empty frames, then add as many additional photos as desired. All frames and objects can be moved, resized, reordered, edited, and deleted. Project edits never modify the original built-in or saved template.

Use Frame color in the selected frame editor to recolor a frame. The six new decorative line-art styles are Scalloped Lace, Ribbon Loops, Beaded Oval, Ornate Scroll, Art Deco, and Postage. They are available in freeform collages too.

Applying a template inside the editor reuses photos in layer order, adopts the template’s canvas shape, and asks before replacing existing content; Undo restores the previous canvas. Templates are editable immediately; no conversion step is needed.

## Scrapbook and clean-grid collections

The gallery now has All, Decorative, Scrapbook, and Clean grids filters. Six scrapbook layouts add tilted and overlapping prints, recolorable washi tape, pins and paper clips, torn-paper borders, and subtle notebook/linen/kraft backgrounds. Nine clean layouts include asymmetric grids, hero photos, and editable title or name cards. Double-tap a caption to change its words, typography, text color, or card color. Every frame can be moved and resized. Choose an individual scrapbook frame’s Frame tab to change its tape, pin, or clip color.


## Wallpaper and personal templates
- Templates → iPhone wallpaper offers eight layouts with room above the photos for a lock-screen clock. Use the current device's native size or enter a different resolution.
- Select a photo → ⋯ → Decorate to add tape, a pin, or a clip. The layer editor’s Frame tab provides decoration and color controls.
- Templates → Save layout as template saves named layouts locally in My templates. Photos become empty slots; frame geometry, colors, decorations, captions, and background colors are retained (background photos are not). Long-press a custom template to delete it.


## Objects
The main editor toolbar includes Stickers: seven shapes, an emoji collection with custom input, and decorative symbols, tape strips, and paper notes. Each object can be moved, resized, rotated, reordered, and deleted. The layer editor provides color, outline (shapes), height, and opacity controls with a pinned preview. Objects are retained in drafts, exported images, and saved templates.

- Woven and Braided frames add recolorable outlined twisted-rope and three-strand plait designs.



## Home Screen screenshot
Choose Canvas → Home Screen screenshot to import a screenshot. The canvas switches to the screenshot’s pixel dimensions so it lines up exactly (Undo reverts this). A quick toggle beside the grid button switches between a faint screenshot behind the artwork and your selected background. Adjust the screenshot opacity in Home Screen settings. Toggling preserves frame layouts, photos, text, objects, and background settings. The screenshot persists with the draft but never appears in exports or saved custom templates.


## Direct editing
Photos, Text, Stickers, Layers, and Projects are visible in the main toolbar. The Canvas menu contains Background & size, Templates, and Home Screen screenshot. Tap to select, drag to move, or use resize and rotation handles. Double-tap or use the pencil to edit. Size, Horizontal, and Vertical sliders provide precise positioning; the selection menu has separate horizontal and vertical centering actions.

Undo and Redo retain up to 30 object-edit snapshots per editor session. Background and guide settings are excluded, and both buttons are available in full-screen mode.

## Wallpaper alignment
Wallpaper PNG exports use the chosen native pixel dimensions without extra scaling. iOS controls its own final crop and effects, so exact placement cannot be guaranteed by the app. Export → Wallpaper alignment tips explains selecting the correct screen dimensions, zooming out in the wallpaper picker, and disabling effects/blur where available. No guessed zoom compensation is applied.


## Frame browsing and focused editing
Edit layer opens photos on Frame, the first tab. Simple, Picture frames, and Decorative preview lists include every frame style; there is no frame-style dropdown. Edits, photo replacements, arrangement, and deletion remain in a local draft until Done. Cancel discards that draft. Deleting within Edit layer requires Done to confirm.

The expand button beside Your canvas hides the main header and controls for a full-screen workspace; the collapse button restores them. Canvas proportions and layer coordinates are preserved. The screenshot toggle sits in the compact 44-point selection area (and stays available in full-screen mode). Layer order and decorations are in Selection actions.

Edit layer keeps the selected layer in full color while fading other layers and graying the background in its live preview. This visual aid does not alter the draft or exported image. Crop retains its dedicated zoomed photo preview.

Edit layer now shows two live previews side by side: the dimmed collage for placement context, and a fitted close-up of only the selected layer. The close-up is upright to make frame and text details easier to inspect; rotation remains visible in the collage. In Crop, the right-hand preview supports pinch and drag.
