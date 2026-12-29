# Changelog

An entry goes into the same commit as the change.

## 0.6.0 — 30 December 2026

- The app installs itself: open it right in the disk image and agree, and it copies itself to
  Applications, replaces an older version there and opens. The image no longer has a link to
  Applications: after dragging, nothing told people to go and open the app.

## 0.5.0 — 30 December 2026

- Nothing switches until you choose a layout for a key. Before, left and right ⌘ worked from the
  first launch, with the first Latin and the first non-Latin layout. If you never chose the layouts
  yourself, choose them once after this update.
- **Launch at Login** is off until you turn it on. If it is on already, it stays on.
- The settings window says what to do first while no layout is chosen.

## 0.4.0 — 29 December 2026

- A layout can also be set for a lone tap of left and right Control. By default they switch nothing.

## 0.3.1 — 29 December 2026

- A new icon, in the app and in the menu bar: a keyboard with the left and right Command keys
  lit.

## 0.3.0 — 29 December 2026

The first version to give to other people.

- A disk image signed with Developer ID and notarized by Apple: other Macs open it
  after the usual question about a file from the internet.
- **Launch at Login** is turned on by itself only for a copy in Applications, not for one started
  from the disk image or Downloads. If it is forbidden in System Settings, that page opens.
- Whether the system started the app at login is taken only from the event that opened it; the app
  no longer reads the login records.
- **About** links to the website and has an address to write to.
- The settings window in Russian has proper margins.
- MIT License.

## 0.2.2 — 11 December 2026

- The icon in the settings window is smaller and sits in the top left corner.

## 0.2.1 — 11 December 2026

- The app icon in the settings window.

## 0.2.0 — 11 December 2026

- A layout can also be set for a lone tap of left and right Option and Shift, in the menu and in the
  settings window. By default they switch nothing.

## 0.1.3 — 3 December 2026

- The settings window opens at every launch by the user, not only at a repeated one; a launch at
  login does not open it.
- **Show in Dock** (off by default); with the Dock icon comes an app menu: Settings… (⌘,), Hide, Quit.

## 0.1.2 — 3 December 2026

- A settings window with the same settings as the menu, for when the menu bar icon is out of reach.
- The menu bar icon can be turned off there.

## 0.1.1 — 3 December 2026

- **Launch at Login** is turned on by itself at the first launch; once turned off, it stays off.

## 0.1.0 — 2 December 2026

- The first version: a lone tap of left or right Command switches the layout.
- A menu bar menu: a layout for each key or Don’t Switch, Launch at Login, About.
- No Accessibility or Input Monitoring permission needed.
- A tap counts even when typing starts right after it.
- English and Russian; the icon of the Ze family.
