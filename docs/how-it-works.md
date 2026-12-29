# How it works

The app is a menu bar agent (`LSUIElement`) with one window, the settings. With **Show in Dock** on,
its activation policy is `.regular` instead of `.accessory`. All it does is three steps: learn that
a modifier key was pressed and released; make sure nothing else was pressed in between; select a
layout.

## Modifier keys without permissions

`NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged)` reports modifier changes in any app.
Unlike presses of ordinary keys, these events arrive without the Accessibility and Input Monitoring
permissions. An event carries the key code and flags in which the left and the right key have bits
of their own:

| Key | Code | Bit in the flags |
|---|---|---|
| left Command | 55 | `0x08` |
| right Command | 54 | `0x10` |
| left Option | 58 | `0x20` |
| right Option | 61 | `0x40` |
| left Control | 59 | `0x01` |
| right Control | 62 | `0x2000` |
| left Shift | 56 | `0x02` |
| right Shift | 60 | `0x04` |

Checked on macOS 15.7.3 with Command: a test app with no permissions at all
(`CGPreflightListenEventAccess()` and `AXIsProcessTrusted()` both `false`) received these events
from a real keyboard. The codes and bits of Option, Control and Shift come from the system headers
(`NX_DEVICE…KEYMASK`). Apple’s documentation does not promise this: if a future macOS stops
delivering the events, the app will have to ask for Input Monitoring and read them through a
`CGEventTap`.

A local monitor of the same events covers the moments when the app itself is active.

## “Nothing else was pressed”: counters and times

Ordinary key presses are not visible without permissions, and there is no need to see them. The
system keeps facts about the session’s events that need no permission and tell *how many* and
*when*, but not *what*:

- `CGEventSource.counterForEventType(.combinedSessionState, …)` — how many presses there were;
- `CGEventSource.secondsSinceLastEventType(.combinedSessionState, …)` — how long ago the last one was.

The app looks at four event types: `keyDown`, `leftMouseDown`, `rightMouseDown`, `otherMouseDown`.
Scrolling does not count, otherwise a tap would fail while a page is still gliding.

The counter alone is not enough. An event reaches the app with a delay (0.4–5 ms when measured), and
by then the counter may include a press made after Command was released: the first letter when typing
fast. Such a press must not cancel the tap. So the time of the last press decides; it runs on the
same clock as the event times:

| The last press was | Conclusion |
|---|---|
| before Command went down | nothing in between: a tap |
| while Command was held | a shortcut, a ⌘-click, a capital letter with Shift: not a tap |
| after Command was released | it hides the times of earlier presses, so the counter decides: exactly one press since Command went down — a tap, more — not |

## What counts as a tap

The logic is in `Sources/ZeLayoutCore/TapDetector.swift`; it does not depend on the system and is
covered by tests. The rules are the same for all eight keys. With Command as the example, it is a tap
if:

- when it went down, no other modifier (Shift, Control, Option, Command) and not its twin on the
  other side was held; Caps Lock being on does not matter;
- no other modifier was pressed before it was released, Control, Fn and Caps Lock included;
- no key or mouse button was pressed while it was held (the table above);
- it was held for no longer than `holdLimit` (0.5 s; a hidden setting in `defaults`).

## Selecting the layout

`TISSelectInputSource` from Text Input Sources (Carbon). The list in the menu is the enabled,
selectable input sources of the keyboard category (`TISCreateInputSourceList`). If the layout is
already on, nothing is called.

The choices are kept in `UserDefaults` (`com.sviriden.layout`): `leftSource` and `rightSource`
(Command), `leftOptionSource`, `rightOptionSource`, and the same for `Control` and `Shift` — an input
source identifier (`com.apple.keylayout.US`) or `-` for Don’t Switch. Until there is a choice, a key
switches nothing.

## Installing

The disk image holds the app alone. Opened from a read-only volume — the image, or the random place
from which macOS may open an app that came from the internet — the app offers to install itself. It
copies itself next to the target, quits a running copy, replaces an older version, opens the
installed copy and quits. The target is `/Applications`, or `~/Applications` without the right to
change the common folder. After **Not Now** it works from the image.

## Launch at login

`SMAppService.mainApp`, off until the user turns it on. The system remembers where the app was, so
turn it on after moving the app to Applications.

A launch by the user opens the settings window, a launch at login does not. The two are told apart
by the event that opened the app: at login, `kAEOpenApplication` carries `keyAELaunchedAsLogInItem`.

## What the app does not do

- It does not intercept or change events: every key reaches other apps as usual.
- It does not use the network and writes no files except its settings and, when you agree to
  install it, its own copy in Applications.
- The debug log (`log stream --level debug --predicate 'subsystem == "com.sviriden.layout"'`) has
  only modifier changes (key code, flags, delay) and switches (key, layout identifier). The system
  does not keep debug messages: they are visible only while `log stream` runs.

## Known limits

- **Shift, Option and Control with no key.** A press without a letter or a click is a tap even if the
  key was held for something else: Shift with scrolling (horizontal scroll), Control with scrolling
  (screen zoom), any of them with a trackpad gesture, when shorter than `holdLimit`. If Dictation is
  set to start on a double press of Control, those presses are taps too.
- **Secure input** (a password field, Terminal with Secure Keyboard Entry): the system does not give
  modifier events to other apps, so nothing switches.
- **Input methods with modes** (Chinese, Japanese, Korean) are listed, but `TISSelectInputSource` is
  known to have trouble with them; not tested.
- **The icon is out of sight** when the menu bar is full (the notch) or a menu bar manager hides it:
  macOS puts a new icon to the left of the others. That is why the settings have a second way in, the
  window.
