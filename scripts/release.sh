#!/bin/bash
# Builds dist/ze-layout-<version>.dmg, the image to give to other people: one app for Apple
# silicon and Intel, signed with Developer ID and notarized by Apple, so it opens without
# warnings. The version comes from Resources/Info.plist; this script does not raise it.
#
# Needs an Apple Developer Program membership:
#   - a "Developer ID Application" certificate in the keychain;
#   - an App Store Connect API team key: APPLE_API_KEY_PATH (the .p8 file), APPLE_API_KEY
#     (key ID) and APPLE_API_ISSUER, in the environment or in the file named by APPLE_API_ENV
#     (~/.config/ze-apps/apple-api.env by default).
set -euo pipefail
cd "$(dirname "$0")/.."

NAME="Ze Layout"
APP="build/$NAME.app"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Resources/Info.plist)"
DMG="dist/ze-layout-$VERSION.dmg"

fail() { echo "$1" >&2; exit 1; }

SETTINGS="${APPLE_API_ENV:-$HOME/.config/ze-apps/apple-api.env}"
# shellcheck source=/dev/null
if [ -f "$SETTINGS" ]; then . "$SETTINGS"; fi
[ -f "${APPLE_API_KEY_PATH:-}" ] && [ -n "${APPLE_API_KEY:-}" ] && [ -n "${APPLE_API_ISSUER:-}" ] ||
    fail "No App Store Connect API key: see the top of this script"
SIGN_IDENTITY="$(security find-identity -v -p codesigning | awk '/"Developer ID Application: / && !found++ {print $2}')"
[ -n "$SIGN_IDENTITY" ] || fail "No Developer ID Application certificate in the keychain"
export SIGN_IDENTITY

WORK="$(mktemp -d)"
trap 'hdiutil detach -quiet "$WORK/volume" 2>/dev/null || true; rm -rf "$WORK"' EXIT

notarize() {
    xcrun notarytool submit "$1" --wait \
        --key "$APPLE_API_KEY_PATH" --key-id "$APPLE_API_KEY" --issuer "$APPLE_API_ISSUER" | tee "$WORK/notary.log"
    grep -q 'status: Accepted' "$WORK/notary.log" || fail "Apple did not accept $1: xcrun notarytool log <id> tells why"
}

swift test
scripts/build-app.sh

echo "== App: notarization"
ditto -c -k --keepParent "$APP" "$WORK/app.zip"
notarize "$WORK/app.zip"
xcrun stapler staple -q "$APP"

echo "== Disk image: notarization"
# The app alone, without a link to Applications: opened from the image, it installs itself.
mkdir -p "$WORK/image" "$WORK/volume" dist
ditto "$APP" "$WORK/image/$NAME.app"
hdiutil create -quiet -ov -volname "$NAME" -srcfolder "$WORK/image" -fs HFS+ -format UDZO "$WORK/image.dmg"
codesign --timestamp --sign "$SIGN_IDENTITY" "$WORK/image.dmg"
notarize "$WORK/image.dmg"
xcrun stapler staple -q "$WORK/image.dmg"

echo "== Checking what people will get"
hdiutil attach -quiet -readonly -nobrowse -mountpoint "$WORK/volume" "$WORK/image.dmg"
GOT="$WORK/volume/$NAME.app"
codesign --verify --deep --strict "$GOT"
xcrun stapler validate -q "$GOT"
spctl --assess --type execute --verbose "$GOT"
spctl --assess --type open --context context:primary-signature --verbose "$WORK/image.dmg"
[ "$(lipo -archs "$GOT/Contents/MacOS/ZeLayout")" = "x86_64 arm64" ] || fail "Not a universal binary"
[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$GOT/Contents/Info.plist")" = "$VERSION" ] || fail "Wrong version in the image"
if strings - "$GOT/Contents/MacOS/ZeLayout" | grep -q "$HOME"; then fail "Paths of this machine are left in the binary"; fi
hdiutil detach -quiet "$WORK/volume"

mv "$WORK/image.dmg" "$DMG"
echo "Built: $DMG, $(du -h "$DMG" | cut -f1 | tr -d ' ')"
shasum -a 256 "$DMG"
