import Foundation
import ZeLayoutCore

/// Text in the user's language; English is the key.
func L(_ english: String) -> String {
    Bundle.main.localizedString(forKey: english, value: english, table: nil)
}

/// Menu and settings titles of the keys, in the order they are listed.
let keyTitles: [(key: ModifierKey, title: String)] = [
    (.leftCommand, L("Left ⌘")), (.rightCommand, L("Right ⌘")),
    (.leftOption, L("Left ⌥")), (.rightOption, L("Right ⌥")),
    (.leftControl, L("Left ⌃")), (.rightControl, L("Right ⌃")),
    (.leftShift, L("Left ⇧")), (.rightShift, L("Right ⇧")),
]
