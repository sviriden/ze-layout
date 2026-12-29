# Ze Layout

One key, one language. A tiny macOS menu bar app: tap **left ⌘** for one keyboard layout and
**right ⌘** for another. The key always does the same thing, whatever layout was on before, so
there is nothing to look up in the menu bar and nothing to cycle through.

Command keeps working as usual: ⌘C or ⌘-click do not switch anything. Only a lone tap counts —
pressed and released within half a second with no other key or mouse button in between. The left and
right **⌥ Option**, **⌃ Control** and **⇧ Shift** can get a layout too. No key
switches anything until you choose a layout for it.

[Website and download](https://layout.sviriden.com) · [По-русски](README.ru.md)

## Why

The usual shortcut is a toggle: the same press turns English on or off depending on what is on
now. Jef Raskin, who started the Macintosh project at Apple, explains in *The Humane Interface* why
such modes make people err. One key per layout has no modes.

macOS cannot bind a layout to a lone modifier key. The usual workaround is Karabiner-Elements
(turn a lone ⌘ into F17/F18) plus Hammerspoon (switch the layout on F17/F18). Ze Layout does just
this one thing:

- **No permissions.** Neither Accessibility nor Input Monitoring: it never sees which keys you type
  ([how](docs/how-it-works.md)).
- **No network, no data.** Nothing is sent or collected, and there is no update check either.
- **Small.** About 0.5 MB, no dependencies, no drivers, no keyboard remapping.

## Install

macOS 13 or later, Apple silicon or Intel.

**Ready-made:** download the disk image from [layout.sviriden.com](https://layout.sviriden.com) and
open Ze Layout in it: the app offers to copy itself to Applications and opens from there. It is
signed with Developer ID and notarized by Apple.

**From source:** you need the Xcode command line tools (`xcode-select --install`).

```bash
scripts/build-app.sh --install
```

This builds `build/Ze Layout.app`, copies it to `/Applications` and launches it.

## Use

- **Left ⌘ / Right ⌘**: pick the layout for each key. Until you do, nothing switches.
- **Left and right ⌥, ⌃ and ⇧**: the same for Option, Control and Shift. With Shift, a change of mind
  switches too: Shift pressed and released without a letter. MacBooks have no right Control; it
  is there for external keyboards.
- **Launch at Login**: off until you turn it on.
- **Show in Menu Bar** (settings window only): turn the icon off if the menu bar is crowded.
- **Show in Dock** (settings window only, off by default): a Dock icon and an app menu.

The menu bar icon has these settings, and so does the window that opens whenever you launch the
app, also while it already runs. The icon may be behind the notch or hidden by a menu bar manager;
the window always works. A launch at login does not open it.

The layouts offered are the ones enabled in System Settings → Keyboard → Input Sources.

How long a key may be held and still count as a tap (0.5 s by default; restart the app after
changing it):

```bash
defaults write com.sviriden.layout holdLimit -float 0.3
```

## Limits

- While a password field is focused (secure input), macOS hides modifier events from other apps, so
  the tap does nothing there.
- Input methods with their own modes (Chinese, Japanese, Korean) are listed, but switching to them
  is not tested.
- Tested on macOS 15 on Apple silicon; macOS 13, 14 and 26 and Intel are not tested.

## Uninstall

Turn **Launch at Login** off, quit the app and move it to the Trash. Its settings go with:

```bash
defaults delete com.sviriden.layout
```

## Development

```bash
swift test               # tap detection tests
scripts/build-app.sh     # build the app bundle
```

[docs/build.md](docs/build.md) — build, signing, release;
[docs/how-it-works.md](docs/how-it-works.md) — how a tap is recognised without permissions;
[CHANGELOG.md](CHANGELOG.md).

[MIT License](LICENSE).
