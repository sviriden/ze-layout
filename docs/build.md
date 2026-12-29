# Build

macOS 13 or later and Xcode or its command line tools with Swift 5.9 or later. Checked with Xcode
26.2 (Swift 6.2) on macOS 15.7. There are no dependencies and no Xcode project: a Swift package
(`Package.swift`) and scripts.

```bash
swift test                        # tests of the core (TapDetector)
scripts/build-app.sh              # build/Ze Layout.app
scripts/build-app.sh --install    # build, copy to /Applications, launch
scripts/release.sh                # dist/ze-layout-<version>.dmg, notarized
```

`build-app.sh` builds a universal release binary (arm64 and x86_64), strips the debug symbols (they
hold the paths of the build machine), puts the bundle together from `Resources/` and signs it.

## Signing

`SIGN_IDENTITY` is the name or fingerprint of a key in the keychain
(`security find-identity -v -p codesigning`):

```bash
SIGN_IDENTITY="Apple Development: …" scripts/build-app.sh --install
```

Without it the signature is ad-hoc. That is enough on your own Mac: the app asks for no
permissions. A permanent key keeps the Launch at Login entry across rebuilds.

The app has the hardened runtime and no entitlements.

## Release

1. Raise `CFBundleShortVersionString` and `CFBundleVersion` (by 1) in `Resources/Info.plist`, add an
   entry to `CHANGELOG.md`, commit.
2. `scripts/release.sh` runs the tests, signs the app with Developer ID, has Apple check the app and
   then the disk image, and checks the result the way Gatekeeper does. What it needs is written at
   the top of the script. It prints the SHA-256 of the image.
3. Tag the commit `v<version>`.

## Icon

`Resources/AppIcon.icns` is made from a 1024 px PNG in the macOS icon shape:

```bash
scripts/icon.sh path/to/icon-macos-1024.png
```

The menu bar icon is the same picture in one colour, drawn in `Sources/ZeLayout/MenuBarIcon.swift`:
a new app icon needs a new drawing there.
