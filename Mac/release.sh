#!/bin/bash
# Run each network operation separately after approval for this build.
set -euo pipefail
cd "$(dirname "$0")/../build/mac"
app=LotsOfFrames.app
plist="$app/Contents/Info.plist"
read_key() { plutil -extract "$1" raw -o - "$plist"; }
account=com.walt.LotsOfFrames.mac
repo=walt11/LotsOfFrames
version=$(read_key CFBundleShortVersionString)
build=$(read_key CFBundleVersion)
tag="mac-$version-$build"
zip="LotsOfFrames-$version-$build.zip"
[[ $(read_key CFBundleIdentifier) == "$account" ]]
[[ $(read_key SUFeedURL) == "https://github.com/$repo/releases/latest/download/appcast.xml" ]]
[[ $(read_key SUPublicEDKey) == "$(sparkle/bin/generate_keys --account "$account" -p)" ]]
codesign --verify --deep --strict -R='anchor apple generic and certificate 1[field.1.2.840.113635.100.6.2.6] exists and certificate leaf[field.1.2.840.113635.100.6.1.13] exists and certificate leaf[subject.OU] = "76BJCJ4Q7X"' "$app"
echo "LotsOfFrames $version ($build)"
sign_update() {
    if [[ -n "${SPARKLE_KEY_FILE:-}" ]]; then
        sparkle/bin/sign_update --ed-key-file - "$@" < "$SPARKLE_KEY_FILE"
    else
        sparkle/bin/sign_update --account "$account" "$@"
    fi
}
case "${1:-}" in
    notarize)
        ditto -c -k --keepParent --sequesterRsrc "$app" ForNotarization.zip
        xcrun notarytool submit ForNotarization.zip --key "${ASC_KEY_PATH:?}" --key-id "${ASC_KEY_ID:?}" --issuer "${ASC_ISSUER_ID:?}" --wait
        xcrun stapler staple "$app"
        xcrun stapler validate "$app"
        spctl --assess --type execute --verbose=2 "$app"
        ;;
    prepare|publish)
        xcrun stapler validate "$app"
        spctl --assess --type execute --verbose=2 "$app"
        ditto -c -k --keepParent --sequesterRsrc "$app" "$zip"
        signature=$(sign_update -p "$zip")
        sign_update --verify "$zip" "$signature"
        cat > appcast.xml <<XML
<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
<channel><title>LotsOfFrames for Mac</title>
  <sparkle:bundleIdentifier>$account</sparkle:bundleIdentifier>
  <item>
    <title>LotsOfFrames $version</title>
    <sparkle:version>$build</sparkle:version>
    <sparkle:shortVersionString>$version</sparkle:shortVersionString>
    <sparkle:minimumSystemVersion>$(read_key LSMinimumSystemVersion)</sparkle:minimumSystemVersion>
    <enclosure url="https://github.com/$repo/releases/download/$tag/$zip" length="$(stat -f%z "$zip")" type="application/octet-stream" sparkle:edSignature="$signature" />
  </item>
</channel></rss>
XML
        sign_update appcast.xml
        sign_update --verify appcast.xml
        swift ../../Mac/verify.swift "$plist" appcast.xml "$zip"
        shasum -a 256 "$zip"
        if [[ "$1" == publish ]]; then
            gh release create "$tag" --repo "$repo" --target "$(git rev-parse HEAD)" "$zip" appcast.xml --latest \
                --title "LotsOfFrames for Mac $version ($build)" \
                --notes "Requires macOS 14 or later on Apple silicon or Intel. Download $zip, extract the app, and move it to Applications. Choose LotsOfFrames → Check for Updates… for future releases."
        fi
        ;;
    *) echo "Usage: Mac/release.sh notarize|prepare|publish" >&2; exit 2 ;;
esac
