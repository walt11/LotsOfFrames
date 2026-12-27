# LotsOfFrames for Mac

The release runs on macOS 14 or newer, on Apple silicon and Intel. Download the ZIP from [GitHub Releases](https://github.com/walt11/LotsOfFrames/releases/latest), expand it, and drag LotsOfFrames to Applications. Open the app from there so the updater can replace it.

## Using the desktop editor

The Projects window offers grid and list views, search, sorting and multi-selection. Pick a canvas size to preview it and name the project, or choose Templates in the sidebar. Recently Deleted and backup import are also in the sidebar.

Choose Phone wallpaper when starting a project or changing the canvas. The menu lists iPhone models and common phone resolutions in pixels. You can also use the Mac display size or enter custom dimensions.

Use the toolbar to import files, choose photos, add text and stickers, select templates or change the background. Dropping files from Finder on the canvas fills empty frames first. Click a frame in Layers and choose **Choose file…** to fill one specific frame.

The Layers panel on the left lists the frontmost item first. Drag rows to change stacking order, right-click for layer actions, or open Arrange for grouping and alignment. Select an item to see its size, angle, position and appearance in the right inspector. Double-click an item for detailed editing. Click the canvas background or choose Canvas in the inspector to change canvas size or background.

In Edit layer, the preview fills the left side and settings stay on the right. Switch between Item and Collage or use the diagonal arrows to expand the preview.

The bottom bar shows export dimensions, empty frames, panel visibility, alignment grid and zoom. Zoom is relative to the fitted canvas and never affects export size.

| Action | Shortcut |
|---|---|
| New project from the library | ⌘N |
| Import from Finder | ⌘I |
| Insert text | ⇧⌘T |
| Browse templates | ⇧⌘L |
| Duplicate selected layer | ⌘D |
| Undo / redo | ⌘Z / ⇧⌘Z |
| Zoom in / out | ⌘= / ⌘− |
| Fit canvas to workspace | ⌘0 |
| Show or hide the grid | ⌘' |
| Export to a file, Photos or the share menu | ⌘E |

Projects are local to the Mac. To transfer a project between devices use the project's backup action and Import backup in the library menu. This does not require a cloud account.

## Updates

The distribution package includes [Sparkle](https://sparkle-project.org/) in a Mac AppKit plug-in. The app checks the latest release feed daily. Use Check for Updates in the app menu or library options. Software Updates in the app menu controls automatic checks and downloads. Keep the LotsOfFrames repository’s latest release reserved for the stable Mac feed. Other releases there should use the GitHub option to leave the latest release unchanged.

## Building and releasing

Open the shared LotsOfFrames scheme on My Mac (Mac Catalyst). Debug builds use a separate app container. The updater is embedded only by the release script. The project is generated with XcodeGen from project.yml. Keep the iOS and Mac identifiers distinct.

1. Set a higher Mac build and marketing version in project.yml, regenerate with xcodegen generate, and run the Mac tests. Run large builds sequentially.
2. Run Mac/package.sh. It checks the Sparkle archive digest, builds both architectures, signs the app and nested software with the local Developer ID Application identity, and checks the signatures. Output stays in build/mac.
3. After authorization for that build, export ASC_KEY_PATH, ASC_KEY_ID and ASC_ISSUER_ID from the local Apple credentials environment. Run Mac/release.sh notarize. It submits to Apple, attaches the ticket and runs Gatekeeper.
4. Run Mac/release.sh prepare to create and verify the signed ZIP and feed locally. The update key is in the login Keychain under the account com.walt.LotsOfFrames.mac. Retain it for future releases. Only its public key belongs in source control. If using a protected Sparkle key file instead, set SPARKLE_KEY_FILE to its path outside the repository. The release script verifies both signatures against the app’s public key before publishing.
5. Commit and push the release source to main before publishing. After approval to publish, run Mac/release.sh publish. It prepares the assets and publishes them together to walt11/LotsOfFrames. Verify the public feed, ZIP signature, stapled ticket and version after downloading.

### Compatibility with Mac builds 13–16

Builds through 1.3.0 (16) check the latest release of `walt11/lotsofframes-support`. The signed feed there points to the same ZIP as the [LotsOfFrames feed](https://github.com/walt11/LotsOfFrames/releases/latest/download/appcast.xml).

For the first approved release built with the new feed URL, publish on LotsOfFrames and verify the public download first. Then copy that exact signed `appcast.xml` to the support repository’s latest release and verify it with the public key from build 16. Leave that release and its referenced ZIP available so older installations can upgrade. Once installed, the new app checks LotsOfFrames directly. Later releases only need publishing on LotsOfFrames.
