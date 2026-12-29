import AppKit

/// Opened straight from the disk image, the app offers to copy itself to Applications and to open
/// from there: after dragging it to Applications nothing happens, and people wonder what is next.
@MainActor
enum Installer {
    /// The disk image is read-only, and so is the random place from which macOS may open an app
    /// that came from the internet. Applications and a build folder are not.
    static var isNeeded: Bool {
        let values = try? Bundle.main.bundleURL.resourceValues(forKeys: [.volumeIsReadOnlyKey])
        return values?.volumeIsReadOnly == true
    }

    /// Asks and installs. True when the installed copy is opening and this one is about to quit.
    static func offer() -> Bool {
        let target = folder.appendingPathComponent(Bundle.main.bundleURL.lastPathComponent, isDirectory: true)

        let alert = NSAlert()
        alert.messageText = L("Install Ze Layout?")
        if let installed = version(at: target), let new = version(at: Bundle.main.bundleURL) {
            alert.informativeText = String(format: L("Version %@ in Applications will be replaced with %@."), installed, new)
        } else {
            alert.informativeText = L("It will be copied to Applications and opened from there.")
        }
        alert.addButton(withTitle: L("Install"))
        alert.addButton(withTitle: L("Not Now"))
        NSApp.activate(ignoringOtherApps: true)
        guard alert.runModal() == .alertFirstButtonReturn else { return false }

        do {
            try install(to: target)
        } catch {
            NSAlert(error: error).runModal()
            return false
        }
        let configuration = NSWorkspace.OpenConfiguration()
        // This copy has the same bundle ID; without a new instance the system would only activate it.
        configuration.createsNewApplicationInstance = true
        NSWorkspace.shared.openApplication(at: target, configuration: configuration) { _, error in
            Task { @MainActor in
                if let error { NSAlert(error: error).runModal() }
                NSApp.terminate(nil)
            }
        }
        return true
    }

    /// Applications, or the user's own Applications folder without the right to change the common one.
    private static var folder: URL {
        let common = URL(fileURLWithPath: "/Applications", isDirectory: true)
        if FileManager.default.isWritableFile(atPath: common.path) { return common }
        return FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Applications", isDirectory: true)
    }

    /// The new copy is complete before the old one is touched.
    private static func install(to target: URL) throws {
        let files = FileManager.default
        try files.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
        let temporary = try files.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: target, create: true)
        defer { try? files.removeItem(at: temporary) }
        let copy = temporary.appendingPathComponent(target.lastPathComponent, isDirectory: true)
        try files.copyItem(at: Bundle.main.bundleURL, to: copy)

        quitOtherCopies()
        if files.fileExists(atPath: target.path) {
            _ = try files.replaceItemAt(target, withItemAt: copy)
        } else {
            try files.moveItem(at: copy, to: target)
        }
    }

    private static func quitOtherCopies() {
        let others = NSRunningApplication.runningApplications(withBundleIdentifier: Bundle.main.bundleIdentifier ?? "")
            .filter { $0 != .current }
        others.forEach { $0.terminate() }
        let deadline = Date().addingTimeInterval(5)
        while others.contains(where: { !$0.isTerminated }), Date() < deadline {
            RunLoop.current.run(until: Date().addingTimeInterval(0.05))
        }
    }

    private static func version(at app: URL) -> String? {
        // Read from the file: Bundle keeps what it has read once.
        let info = NSDictionary(contentsOf: app.appendingPathComponent("Contents/Info.plist"))
        return info?["CFBundleShortVersionString"] as? String
    }
}
