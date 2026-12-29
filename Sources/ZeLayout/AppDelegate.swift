import AppKit
import os
import ZeLayoutCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private var detector = TapDetector(holdLimit: Settings.holdLimit)
    private var monitors: [Any] = []
    /// Debug messages only: `log stream --level debug --predicate 'subsystem == "com.sviriden.layout"'`.
    private let logger = Logger(subsystem: "com.sviriden.layout", category: "switch")
    private lazy var settingsWindow = SettingsWindow(actions: .init(
        setLaunchAtLogin: { [weak self] on in self?.setLaunchAtLogin(on) },
        setIconShown: { [weak self] shown in self?.setIconShown(shown) },
        setDockShown: { [weak self] shown in self?.setDockShown(shown) },
        about: { [weak self] in self?.showAbout() }
    ))

    func applicationDidFinishLaunching(_ notification: Notification) {
        let startedAtLogin = LoginItem.startedApp
        if Installer.isNeeded, !startedAtLogin, Installer.offer() { return }

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = MenuBarIcon.image()
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
        statusItem.isVisible = Settings.showIcon
        NSApp.mainMenu = mainMenu()

        // A launch by the user opens the settings, so they are always one launch away;
        // a launch by the system at login stays silent.
        if !startedAtLogin {
            settingsWindow.show()
        }

        // Modifier changes reach a global monitor without any privacy permission;
        // the local one covers the moments when this app itself is active.
        if let monitor = NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged, handler: { [weak self] event in
            self?.modifiersChanged(event)
        }) {
            monitors.append(monitor)
        }
        if let monitor = NSEvent.addLocalMonitorForEvents(matching: .flagsChanged, handler: { [weak self] event in
            self?.modifiersChanged(event)
            return event
        }) {
            monitors.append(monitor)
        }
    }

    /// Launching the app again while it runs opens the settings: the way in when the menu bar
    /// icon is turned off or hidden.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        // Nothing to show yet while the app asks whether to install itself.
        if statusItem != nil { settingsWindow.show() }
        return false
    }

    /// Menus for when the app is in the Dock, and keyboard shortcuts in the settings window.
    private func mainMenu() -> NSMenu {
        let appMenu = NSMenu()
        let about = NSMenuItem(title: L("About Ze Layout"), action: #selector(showAbout), keyEquivalent: "")
        about.target = self
        appMenu.addItem(about)
        appMenu.addItem(.separator())
        let settings = NSMenuItem(title: L("Settings…"), action: #selector(showSettings), keyEquivalent: ",")
        settings.target = self
        appMenu.addItem(settings)
        appMenu.addItem(.separator())
        appMenu.addItem(NSMenuItem(title: L("Hide Ze Layout"), action: #selector(NSApplication.hide(_:)), keyEquivalent: "h"))
        appMenu.addItem(NSMenuItem(title: L("Quit Ze Layout"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))

        let windowMenu = NSMenu(title: L("Window"))
        windowMenu.addItem(NSMenuItem(title: L("Close"), action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w"))

        let menu = NSMenu()
        for (title, submenu) in [("Ze Layout", appMenu), (L("Window"), windowMenu)] {
            let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
            item.submenu = submenu
            menu.addItem(item)
        }
        return menu
    }

    @objc private func showSettings() {
        settingsWindow.show()
    }

    // MARK: Switching

    private func modifiersChanged(_ event: NSEvent) {
        let now = ProcessInfo.processInfo.systemUptime
        // Shows whether modifier events arrive at all, and how late: the first thing to check
        // if switching stops working.
        logger.debug("modifiers: key \(event.keyCode) flags \(String(event.modifierFlags.rawValue, radix: 16), privacy: .public), \((now - event.timestamp) * 1000, format: .fixed(precision: 1)) ms ago")
        guard let key = detector.modifiersChanged(
            keyCode: event.keyCode,
            flags: event.modifierFlags.rawValue,
            time: event.timestamp,
            activity: Self.inputActivity(now: now)
        ) else { return }
        let target = Settings.target(key)
        logger.debug("\(key.rawValue, privacy: .public) tap → \(target ?? "nothing", privacy: .public)")
        if let target, let source = InputSources.enabled().first(where: { $0.id == target }) {
            InputSources.select(source)
        }
    }

    /// How many key and mouse button presses the session has seen and when the last one was.
    /// These system counters need no permission and reveal nothing about which keys were pressed.
    /// `now` is the system uptime, the clock of event timestamps.
    private static func inputActivity(now: TimeInterval) -> InputActivity {
        let types: [CGEventType] = [.keyDown, .leftMouseDown, .rightMouseDown, .otherMouseDown]
        var activity = InputActivity(presses: 0, lastPress: -.infinity)
        for type in types {
            activity.presses += UInt64(CGEventSource.counterForEventType(.combinedSessionState, eventType: type))
            let since = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: type)
            activity.lastPress = max(activity.lastPress, now - since)
        }
        return activity
    }

    // MARK: Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let sources = InputSources.enabled()
        for (key, title) in keyTitles {
            menu.addItem(keyItem(title, key: key, sources: sources))
        }
        menu.addItem(.separator())

        let login = NSMenuItem(title: L("Launch at Login"), action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
        login.target = self
        login.state = LoginItem.isOn ? .on : .off
        menu.addItem(login)
        menu.addItem(.separator())

        let about = NSMenuItem(title: L("About Ze Layout"), action: #selector(showAbout), keyEquivalent: "")
        about.target = self
        menu.addItem(about)
        menu.addItem(NSMenuItem(title: L("Quit Ze Layout"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }

    private func keyItem(_ title: String, key: ModifierKey, sources: [InputSource]) -> NSMenuItem {
        let target = Settings.target(key)
        let submenu = NSMenu()
        for source in sources {
            submenu.addItem(choiceItem(source.name, id: source.id, key: key, checked: source.id == target))
        }
        submenu.addItem(.separator())
        submenu.addItem(choiceItem(L("Don’t Switch"), id: Settings.off, key: key, checked: target == nil))

        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.submenu = submenu
        return item
    }

    private func choiceItem(_ title: String, id: String, key: ModifierKey, checked: Bool) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: #selector(choose(_:)), keyEquivalent: "")
        item.target = self
        item.representedObject = Choice(key: key, id: id)
        item.state = checked ? .on : .off
        return item
    }

    private struct Choice {
        let key: ModifierKey
        let id: String
    }

    @objc private func choose(_ item: NSMenuItem) {
        guard let choice = item.representedObject as? Choice else { return }
        Settings.store(choice.id, for: choice.key)
    }

    @objc private func toggleLaunchAtLogin() {
        setLaunchAtLogin(!LoginItem.isOn)
    }

    private func setLaunchAtLogin(_ on: Bool) {
        do {
            try LoginItem.set(on)
        } catch {
            NSApp.activate(ignoringOtherApps: true)
            NSAlert(error: error).runModal()
        }
    }

    private func setIconShown(_ shown: Bool) {
        Settings.showIcon = shown
        statusItem.isVisible = shown
    }

    private func setDockShown(_ shown: Bool) {
        Settings.showInDock = shown
        NSApp.setActivationPolicy(shown ? .regular : .accessory)
        // Leaving the Dock deactivates the app and hides its window for a moment.
        DispatchQueue.main.async { self.settingsWindow.show() }
    }

    @objc private func showAbout() {
        let centered = NSMutableParagraphStyle()
        centered.alignment = .center
        let style: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize),
            .foregroundColor: NSColor.labelColor,
            .paragraphStyle: centered,
        ]
        func link(_ title: String, _ address: String) -> NSAttributedString {
            NSAttributedString(string: title, attributes: style.merging([.link: address]) { $1 })
        }

        let credits = NSMutableAttributedString(
            string: L("Tap Command, Option, Control or Shift to switch the keyboard layout.\nNo network access. Nothing is collected.") + "\n\n",
            attributes: style
        )
        let site = L("layout.sviriden.com")
        credits.append(link(site, "https://" + site))
        credits.append(NSAttributedString(string: " · ", attributes: style))
        credits.append(link("app@sviriden.com", "mailto:app@sviriden.com"))

        NSApp.activate(ignoringOtherApps: true)
        NSApp.orderFrontStandardAboutPanel(options: [.credits: credits])
    }
}
