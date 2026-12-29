import Carbon

/// A keyboard layout or input method enabled in System Settings.
struct InputSource {
    let id: String
    let name: String
    fileprivate let ref: TISInputSource
}

/// Thin wrapper over Text Input Sources, which works on the main thread only.
@MainActor
enum InputSources {
    /// Sources the user can switch to, in the order of the system input menu.
    static func enabled() -> [InputSource] {
        let filter: [CFString: Any] = [
            kTISPropertyInputSourceCategory: kTISCategoryKeyboardInputSource as Any,
            kTISPropertyInputSourceIsSelectCapable: true,
        ]
        guard let list = TISCreateInputSourceList(filter as CFDictionary, false)?
            .takeRetainedValue() as? [TISInputSource]
        else { return [] }
        return list.compactMap { ref in
            guard let id = string(ref, kTISPropertyInputSourceID) else { return nil }
            return InputSource(
                id: id,
                name: string(ref, kTISPropertyLocalizedName) ?? id,
                ref: ref
            )
        }
    }

    private static func currentID() -> String? {
        guard let ref = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue() else { return nil }
        return string(ref, kTISPropertyInputSourceID)
    }

    static func select(_ source: InputSource) {
        guard source.id != currentID() else { return }
        TISSelectInputSource(source.ref)
    }

    private static func string(_ ref: TISInputSource, _ key: CFString) -> String? {
        guard let pointer = TISGetInputSourceProperty(ref, key) else { return nil }
        return Unmanaged<CFString>.fromOpaque(pointer).takeUnretainedValue() as String
    }
}
