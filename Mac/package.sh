#!/bin/bash
# Developer ID distribution, independent of the iOS App Store archive.
set -euo pipefail
cd "$(dirname "$0")/.."
out="$PWD/build/mac"
mkdir -p "$out"
sparkle="$out/sparkle"
archive="$out/Sparkle-2.11.1.tar.xz"
if [[ ! -f "$archive" ]]; then
    curl --fail --location --retry 3 -o "$archive.part" https://github.com/sparkle-project/Sparkle/releases/download/2.11.1/Sparkle-2.11.1.tar.xz
    mv "$archive.part" "$archive"
fi
echo "d1ab0b72bb04127d1bc3c530a65521a69399149c772d18937e4b5a18a73ade98  $archive" | shasum -a 256 -c -
rm -rf "$sparkle"
mkdir "$sparkle"
tar xf "$archive" -C "$sparkle"
derived=${DERIVED_DATA:-"$out/DerivedData"}
xcodebuild -project LotsOfFrames.xcodeproj -scheme LotsOfFrames -configuration Release \
    -destination 'platform=macOS,variant=Mac Catalyst' -derivedDataPath "$derived" -jobs 3 \
    CODE_SIGNING_ALLOWED=NO ONLY_ACTIVE_ARCH=NO build
app="$out/LotsOfFrames.app"
rm -rf "$app"
ditto "$derived/Build/Products/Release-maccatalyst/LotsOfFrames.app" "$app"
framework="$app/Contents/Frameworks/Sparkle.framework"
plugin="$app/Contents/PlugIns/Updates.bundle"
mkdir -p "$plugin/Contents/MacOS" "$app/Contents/Frameworks"
ditto "$sparkle/Sparkle.framework" "$framework"
cp "$sparkle/LICENSE" "$app/Contents/Resources/Sparkle-LICENSE.txt"
cp Mac/Updates.plist "$plugin/Contents/Info.plist"
xcrun clang -arch arm64 -arch x86_64 -mmacosx-version-min=14.0 -fobjc-arc -bundle Mac/UpdateController.m \
    -F"$sparkle" -framework AppKit -framework Sparkle -Wl,-rpath,@executable_path/../Frameworks -o "$plugin/Contents/MacOS/Updates"
identity="Developer ID Application: John Walter (76BJCJ4Q7X)"
sign() { codesign --force --sign "$identity" --timestamp --options runtime "$@"; }
version="$framework/Versions/B"
sign --preserve-metadata=entitlements "$version/XPCServices/Downloader.xpc"
sign "$version/XPCServices/Installer.xpc"
sign "$version/Autoupdate"
sign "$version/Updater.app"
sign "$framework"
sign "$plugin"
sign --entitlements Mac/LotsOfFrames.entitlements "$app"
codesign --verify --deep --strict --verbose=2 "$app"
codesign -dv --verbose=4 "$app"
for arch in arm64 x86_64; do lipo "$app/Contents/MacOS/LotsOfFrames" -verify_arch "$arch"; done
ditto -c -k --keepParent --sequesterRsrc "$app" "$out/ForNotarization.zip"
