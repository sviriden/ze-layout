import Foundation
import ZeLayoutCore

/// What each modifier key switches to. Stored in the app's user defaults.
enum Settings {
    /// Stored instead of a source ID when the key must not switch anything.
    static let off = "-"

    /// The Command keys keep the names they had when they were the only ones.
    private static func name(_ key: ModifierKey) -> String {
        switch key {
        case .leftCommand: return "leftSource"
        case .rightCommand: return "rightSource"
        default: return key.rawValue + "Source"
        }
    }

    static func store(_ id: String, for key: ModifierKey) {
        UserDefaults.standard.set(id, forKey: name(key))
    }

    /// Source ID the user has chosen for the key. Nil until then: the app changes nothing on a Mac
    /// before it is told to.
    static func target(_ key: ModifierKey) -> String? {
        let stored = UserDefaults.standard.string(forKey: name(key))
        return stored == off ? nil : stored
    }

    /// Whether the menu bar icon is shown. Off, the settings open when the app is launched again.
    static var showIcon: Bool {
        get { UserDefaults.standard.object(forKey: "showIcon") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "showIcon") }
    }

    /// Whether the app has a Dock icon. Off by default: the app lives in the menu bar.
    static var showInDock: Bool {
        get { UserDefaults.standard.bool(forKey: "showInDock") }
        set { UserDefaults.standard.set(newValue, forKey: "showInDock") }
    }

    /// A key held longer than this (seconds) is not a tap.
    /// Hidden setting: `defaults write com.sviriden.layout holdLimit -float 0.3`.
    static var holdLimit: TimeInterval {
        let value = UserDefaults.standard.double(forKey: "holdLimit")
        return value > 0 ? value : 0.5
    }
}
