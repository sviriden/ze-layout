#!/bin/bash
# Builds build/Ze Layout.app: release build for Apple silicon and Intel, resources, signature.
#
#   scripts/build-app.sh             sign with SIGN_IDENTITY, ad-hoc without it
#   scripts/build-app.sh --install   also copy to /Applications and launch
#
# SIGN_IDENTITY is the name or hash of a signing identity in the keychain
# (security find-identity -v -p codesigning). An ad-hoc signature is good for your own Mac only;
# the image to give to other people is built by scripts/release.sh.
set -euo pipefail
cd "$(dirname "$0")/.."

APP="build/Ze Layout.app"

swift build -c release --arch arm64 --arch x86_64
BIN="$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)/ZeLayout"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/ZeLayout"
# Debug symbols carry the paths of this machine; the app does not need them.
strip -S "$APP/Contents/MacOS/ZeLayout"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp -R Resources/en.lproj Resources/ru.lproj "$APP/Contents/Resources/"
cp Resources/AppIcon.icns "$APP/Contents/Resources/"

if [ -n "${SIGN_IDENTITY:-}" ]; then
    codesign --force --options runtime --timestamp --sign "$SIGN_IDENTITY" "$APP"
else
    codesign --force --options runtime --sign - "$APP"
fi
codesign --verify --strict "$APP"
echo "Built: $APP ($(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP/Contents/Info.plist"))"

if [ "${1:-}" = "--install" ]; then
    osascript -e 'tell application id "com.sviriden.layout" to quit' 2>/dev/null || true
    rm -rf "/Applications/Ze Layout.app"
    cp -R "$APP" /Applications/
    open "/Applications/Ze Layout.app"
    echo "Installed and launched: /Applications/Ze Layout.app"
fi
