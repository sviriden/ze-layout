import AppKit
import ZeLayoutCore

/// The same choices as the menu bar menu, in a window. The menu bar icon can be turned off,
/// hidden behind the notch or by a menu bar manager, so the app also opens this window
/// when it is launched again from Finder, Spotlight or Launchpad.
@MainActor
final class SettingsWindow: NSObject, NSWindowDelegate {
    struct Actions {
        let setLaunchAtLogin: (Bool) -> Void
        let setIconShown: (Bool) -> Void
        let setDockShown: (Bool) -> Void
        let about: () -> Void
    }

    private let actions: Actions
    private let window: NSWindow
    private let popups = keyTitles.map { _ in NSPopUpButton() }
    private let login = NSButton(checkboxWithTitle: L("Launch at Login"), target: nil, action: nil)
    private let icon = NSButton(checkboxWithTitle: L("Show in Menu Bar"), target: nil, action: nil)
    private let dock = NSButton(checkboxWithTitle: L("Show in Dock"), target: nil, action: nil)
    private let note = NSTextField(wrappingLabelWithString: "")

    init(actions: Actions) {
        self.actions = actions
        window = NSWindow(contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: true)
        super.init()

        for (index, popup) in popups.enumerated() {
            popup.target = self
            popup.action = #selector(choose(_:))
            popup.tag = index
        }
        login.target = self
        login.action = #selector(toggleLogin)
        icon.target = self
        icon.action = #selector(toggleIcon)
        dock.target = self
        dock.action = #selector(toggleDock)

        let grid = NSGridView(views: zip(keyTitles, popups).map { [label($0.title), $1] } + [
            [NSGridCell.emptyContentView, login],
            [NSGridCell.emptyContentView, icon],
            [NSGridCell.emptyContentView, dock],
        ])
        grid.column(at: 0).xPlacement = .trailing
        grid.rowAlignment = .firstBaseline
        grid.rowSpacing = 10
        grid.columnSpacing = 8

        // The app icon in the top left corner: something to recognise the app by.
        // A macOS icon has a transparent margin (the shape is 824 of 1024 px); the image view
        // overflows its box by that margin, so the visible shape lines up with the window insets.
        let logoSize: CGFloat = 52
        let logo = NSImageView(image: NSApp.applicationIconImage)
        logo.imageScaling = .scaleProportionallyUpOrDown
        logo.setAccessibilityElement(false)
        logo.translatesAutoresizingMaskIntoConstraints = false
        let logoBox = NSView()
        logoBox.addSubview(logo)
        NSLayoutConstraint.activate([
            logoBox.widthAnchor.constraint(equalToConstant: logoSize),
            logoBox.heightAnchor.constraint(equalToConstant: logoSize),
            logo.widthAnchor.constraint(equalToConstant: logoSize * 1024 / 824),
            logo.heightAnchor.constraint(equalTo: logo.widthAnchor),
            logo.centerXAnchor.constraint(equalTo: logoBox.centerXAnchor),
            logo.centerYAnchor.constraint(equalTo: logoBox.centerYAnchor),
        ])
        let top = NSStackView(views: [logoBox, grid])
        top.alignment = .top
        top.spacing = 16

        note.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        note.textColor = .secondaryLabelColor
        note.preferredMaxLayoutWidth = 320

        let about = NSButton(title: L("About Ze Layout"), target: self, action: #selector(showAbout))
        let quit = NSButton(title: L("Quit Ze Layout"), target: NSApp, action: #selector(NSApplication.terminate(_:)))
        let buttons = NSStackView(views: [about, NSView(), quit])
        buttons.distribution = .fill

        let stack = NSStackView(views: [top, note, buttons])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 16
        stack.edgeInsets = NSEdgeInsets(top: 20, left: 20, bottom: 20, right: 20)
        buttons.widthAnchor.constraint(equalTo: stack.widthAnchor, constant: -40).isActive = true
        note.widthAnchor.constraint(equalTo: buttons.widthAnchor).isActive = true
        top.widthAnchor.constraint(lessThanOrEqualTo: buttons.widthAnchor).isActive = true

        window.title = "Ze Layout"
        window.contentView = stack
        window.isReleasedWhenClosed = false
        window.delegate = self
    }

    func show() {
        refresh()
        window.setContentSize(window.contentView!.fittingSize)
        if !window.isVisible { window.center() }
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    func windowDidBecomeKey(_ notification: Notification) {
        refresh()
    }

    /// Input sources and the login item can change outside the app.
    private func refresh() {
        let sources = InputSources.enabled()
        for (entry, popup) in zip(keyTitles, popups) {
            fill(popup, key: entry.key, sources: sources)
        }
        login.state = LoginItem.isOn ? .on : .off
        icon.state = Settings.showIcon ? .on : .off
        dock.state = Settings.showInDock ? .on : .off
        refreshNote()
    }

    /// A new user sees what to do first; nothing switches until then.
    private func refreshNote() {
        let chosen = keyTitles.contains { Settings.target($0.key) != nil }
        note.stringValue = chosen
            ? L("This window opens whenever you launch Ze Layout from Applications or Spotlight.")
            : L("Nothing switches yet. Choose the layouts, for example for left and right ⌘.")
    }

    private func fill(_ popup: NSPopUpButton, key: ModifierKey, sources: [InputSource]) {
        let target = Settings.target(key)
        let menu = NSMenu()
        for source in sources {
            menu.addItem(item(source.name, id: source.id))
        }
        menu.addItem(.separator())
        menu.addItem(item(L("Don’t Switch"), id: Settings.off))
        popup.menu = menu
        popup.selectItem(at: menu.items.firstIndex { ($0.representedObject as? String) == (target ?? Settings.off) } ?? -1)
    }

    private func item(_ title: String, id: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.representedObject = id
        return item
    }

    private func label(_ text: String) -> NSTextField {
        NSTextField(labelWithString: text)
    }

    @objc private func choose(_ popup: NSPopUpButton) {
        guard let id = popup.selectedItem?.representedObject as? String else { return }
        Settings.store(id, for: keyTitles[popup.tag].key)
        refreshNote()
    }

    @objc private func toggleLogin() {
        actions.setLaunchAtLogin(login.state == .on)
        refresh()
    }

    @objc private func toggleIcon() {
        actions.setIconShown(icon.state == .on)
    }

    @objc private func toggleDock() {
        actions.setDockShown(dock.state == .on)
    }

    @objc private func showAbout() {
        actions.about()
    }
}
