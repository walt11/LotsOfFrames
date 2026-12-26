# LotsOfFrames for Mac

The release runs on macOS 14 or newer, on Apple silicon and Intel. Download the ZIP from [GitHub Releases](https://github.com/walt11/lotsofframes-support/releases/latest), expand it, and drag LotsOfFrames to Applications. Open the app from there so the updater can replace it.

## Using the desktop editor

Create a project with ⌘N. Choose a canvas and start blank or from a template. Open Templates with ⇧⌘L, including Build a grid, A Year in Photos and Books Read. Use ⌘I or drop images from Finder onto the canvas. The Photos picker remains available. Use ⇧⌘T for text. Select a layer on the right and click the pencil to edit it, or double-click it on the canvas. Arrange lets you select multiple layers, group them and change their order. Use ⌘Z and ⇧⌘Z to undo and redo. Use ⌘E to export to a file, Photos, or the share menu.

Projects are local to the Mac. To transfer a project between devices use the project's backup action and Import backup in the library menu. This does not require a cloud account.

## Updates

The distribution package includes [Sparkle](https://sparkle-project.org/) in a Mac AppKit plug-in. The app checks the latest release feed daily. Use Check for Updates in the app menu or library options. Software Updates in the app menu controls automatic checks and downloads. Keep the public support repository's latest release reserved for the stable Mac feed. Other releases there should use the GitHub option to leave the latest release unchanged.

## Building and releasing

Open the shared LotsOfFrames scheme on My Mac (Mac Catalyst). Debug builds use a separate app container. The updater is embedded only by the release script. The project is generated with XcodeGen from project.yml. Keep the iOS and Mac identifiers distinct.

1. Set a higher Mac build and marketing version in project.yml, regenerate with xcodegen generate, and run the Mac tests. Run large builds sequentially.
2. Run Mac/package.sh. It checks the Sparkle archive digest, builds both architectures, signs the app and nested software with the local Developer ID Application identity, and checks the signatures. Output stays in build/mac.
3. After authorization for that build, export ASC_KEY_PATH, ASC_KEY_ID and ASC_ISSUER_ID from the local Apple credentials environment. Run Mac/release.sh notarize. It submits to Apple, attaches the ticket and runs Gatekeeper.
4. Run Mac/release.sh prepare to create and verify the signed ZIP and feed locally. The update key is in the login Keychain under the account com.walt.LotsOfFrames.mac. Retain it for future releases. Only its public key belongs in source control. If using a protected Sparkle key file instead, set SPARKLE_KEY_FILE to its path outside the repository. The release script verifies both signatures against the app’s public key before publishing.
5. After approval to publish, run Mac/release.sh publish. It prepares the assets and publishes them together to walt11/lotsofframes-support. Verify the public feed, ZIP signature, stapled ticket and version after downloading.

The private app repository contains the sources. Only the signed binary archive and signed feed go to the public release repository.
