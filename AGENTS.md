# Ze Layout — instructions for agents

Read by Codex directly and by Claude Code through the import in `CLAUDE.md`.

A macOS menu bar app: a lone tap of a Command, Option, Control or Shift key (left or right)
selects a keyboard layout. Swift and AppKit, no dependencies, bundle ID `com.sviriden.layout`, macOS 13+.

- `Sources/ZeLayoutCore/` — recognising a lone tap (`TapDetector`), no system calls; tests in
  `Tests/ZeLayoutCoreTests/`.
- `Sources/ZeLayout/` — the app: menu and events (`AppDelegate`), settings window
  (`SettingsWindow`), menu bar icon (`MenuBarIcon`), layouts (`InputSources`), launch at login
  (`LoginItem`), copying itself from the disk image to Applications (`Installer`), stored settings
  (`Settings`), titles and translation (`Titles`).
- `Resources/` — `Info.plist` (holds the version), icon, strings: English is the key in the code,
  Russian is in `ru.lproj/Localizable.strings`.
- `scripts/` — `build-app.sh` builds the app, `release.sh` the notarized disk image, `icon.sh` the icon.
- `docs/` — [build.md](docs/build.md), [how-it-works.md](docs/how-it-works.md).

## Check

```bash
swift test
scripts/build-app.sh
```

A script cannot fake key presses for the app (that takes the Accessibility permission): check
switching by hand or in the debug log —
`log stream --level debug --predicate 'subsystem == "com.sviriden.layout"'`.

## Rules

- **One job**: a modifier key selects a layout. New settings and windows only when asked for.
- **No permissions.** The app asks for neither Accessibility nor Input Monitoring and never reads
  ordinary keys. That is its main point; a change that needs a permission is the owner’s decision.
- **Nothing by itself.** Until the user chooses, no key switches anything and the app does not launch at
  login.
- **No network, analytics or third-party packages.**
- **Language.** Code, comments, documents and commit messages are in English; `README.ru.md` mirrors `README.md`. The
  interface is in English and Russian: a new string goes to `ru.lproj` at once.
- **Version.** A build that goes to users has a new version in `Resources/Info.plist` and an entry in
  `CHANGELOG.md`, in the same commit.
- **Documents are part of the change**: behaviour — both READMEs and `docs/how-it-works.md`; build —
  `docs/build.md`.
- **Keep out of the repository**: signing key names and fingerprints, API keys, private addresses.
