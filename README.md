<img src="LotsOfFrames/Assets.xcassets/AppIcon.appiconset/AppIcon.png" width="96" alt="LotsOfFrames app icon" align="right">

# LotsOfFrames

Create photo collages, reading journals, monthly photo calendars, and phone wallpapers on iPhone, iPad, and Mac. Start with a blank canvas, choose a [template](Design/TemplateCatalogue.png), or build a grid for up to 100 photos.

[Download for Mac](https://github.com/walt11/LotsOfFrames/releases/latest) · [User guide](UserGuide.md) · [Mac shortcuts and updates](Mac/README.md)

## Make a collage

1. Create a project and choose a canvas size. For a phone wallpaper, use the device dimensions or choose a phone preset on Mac.
2. Choose **Templates → Build a grid**. Set the photo count, pick Auto, Portrait, or Landscape, and adjust the spacing. Set spacing to zero for an edge-to-edge grid.
3. Add photos in the order you want them to fill the frames. Double-tap or double-click an item to edit it. Switch between **Item** and **Collage** to see a close-up or the whole layout.
4. Add text, stickers, and a background. Export a PNG or JPEG, or save the layout as a reusable template.

Projects save locally. To move an editable project to another device, export a project backup and import it from the destination library. The backup includes the original photos.

## Install on Mac

Download the ZIP from the [latest release](https://github.com/walt11/LotsOfFrames/releases/latest), unzip it, and move LotsOfFrames to Applications. The notarized app supports Apple silicon and Intel Macs running macOS 14 or later. Choose **LotsOfFrames → Check for Updates** to check manually.

## Build from source

Open [LotsOfFrames.xcodeproj](LotsOfFrames.xcodeproj) in Xcode and select the **LotsOfFrames** scheme. Choose an iPhone or iPad simulator running iOS or iPadOS 17 or later, or **My Mac (Mac Catalyst)**. Press **⌘R** to run. For a physical device, configure signing for your own team and bundle identifier.

The generated Xcode project is checked in. To change project settings, edit [project.yml](project.yml) and run `xcodegen generate`. The [Mac release guide](Mac/README.md#building-and-releasing) describes how distribution builds include the Sparkle updater.

## Run tests

Use **⌘U** in Xcode or run the following commands from the repository root. Substitute an installed simulator name if needed.

```sh
xcodebuild test -project LotsOfFrames.xcodeproj -scheme LotsOfFrames \
  -destination 'platform=iOS Simulator,name=iPhone 17' -parallel-testing-enabled NO

xcodebuild test -project LotsOfFrames.xcodeproj -scheme LotsOfFrames \
  -destination 'platform=macOS,variant=Mac Catalyst' -only-testing:LotsOfFramesTests
```

The tests cover project recovery, template geometry, selection handles, image rendering, editor workflows, and export dimensions.

## Source map

| Directory | Contents |
| --- | --- |
| [LotsOfFrames](LotsOfFrames/) | Shared SwiftUI editor, canvas renderer, templates, and local project storage |
| [Mac](Mac/) | Mac configuration, updater integration, and distribution scripts |
| [LotsOfFramesTests](LotsOfFramesTests/) | Model, rendering, persistence, and Mac tests |
| [LotsOfFramesUITests](LotsOfFramesUITests/) | iPhone and iPad interface tests |
