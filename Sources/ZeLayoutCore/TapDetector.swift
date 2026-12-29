import Foundation

/// The modifier keys whose lone tap can switch the layout.
public enum ModifierKey: String, CaseIterable, Sendable {
    case leftCommand, rightCommand, leftOption, rightOption, leftControl, rightControl, leftShift, rightShift

    /// Virtual key code (kVK_Command, kVK_RightCommand, kVK_Option, …).
    var keyCode: UInt16 {
        switch self {
        case .leftCommand: return 55
        case .rightCommand: return 54
        case .leftOption: return 58
        case .rightOption: return 61
        case .leftControl: return 59
        case .rightControl: return 62
        case .leftShift: return 56
        case .rightShift: return 60
        }
    }

    /// Device-dependent bit telling the left key from the right one (NX_DEVICELCMDKEYMASK, …).
    var deviceBit: UInt {
        switch self {
        case .leftCommand: return 0x08
        case .rightCommand: return 0x10
        case .leftOption: return 0x20
        case .rightOption: return 0x40
        case .leftControl: return 0x01
        case .rightControl: return 0x2000
        case .leftShift: return 0x02
        case .rightShift: return 0x04
        }
    }

    /// The same key on the other side of the keyboard.
    var twin: ModifierKey {
        switch self {
        case .leftCommand: return .rightCommand
        case .rightCommand: return .leftCommand
        case .leftOption: return .rightOption
        case .rightOption: return .leftOption
        case .leftControl: return .rightControl
        case .rightControl: return .leftControl
        case .leftShift: return .rightShift
        case .rightShift: return .leftShift
        }
    }

    /// Device-independent bit shared by the key and its twin (NSEvent.ModifierFlags).
    var flag: UInt {
        switch self {
        case .leftCommand, .rightCommand: return TapDetector.command
        case .leftOption, .rightOption: return TapDetector.option
        case .leftControl, .rightControl: return TapDetector.control
        case .leftShift, .rightShift: return TapDetector.shift
        }
    }
}

/// What is known about key and mouse button presses without seeing them:
/// how many there have been and when the last one happened.
public struct InputActivity: Sendable {
    /// Grows by one with every key or mouse button press.
    public var presses: UInt64
    /// Time of the most recent press, on the same clock as the event times.
    public var lastPress: TimeInterval

    public init(presses: UInt64, lastPress: TimeInterval) {
        self.presses = presses
        self.lastPress = lastPress
    }
}

/// Recognises a lone tap of a modifier key: pressed and released with nothing in between.
///
/// Fed with every modifier change (`flagsChanged`) together with the input activity sampled when
/// the event is handled. Events arrive a little after they happen, so the sample may already
/// include a press made after the event; the times sort that out.
public struct TapDetector {
    /// A key held longer than this is not a tap.
    public var holdLimit: TimeInterval

    private struct Pending {
        let key: ModifierKey
        let time: TimeInterval
        let presses: UInt64
    }

    private var pending: Pending?

    public init(holdLimit: TimeInterval = 0.5) {
        self.holdLimit = holdLimit
    }

    // Device-independent modifier bits (NSEvent.ModifierFlags). Caps Lock and Fn are left out:
    // Caps Lock stays set while it is on, and neither makes a shortcut by itself.
    static let shift: UInt = 1 << 17
    static let control: UInt = 1 << 18
    static let option: UInt = 1 << 19
    static let command: UInt = 1 << 20

    /// - Parameters:
    ///   - time: when the modifier changed (the event's own timestamp).
    ///   - activity: input activity sampled now, while handling the event.
    /// - Returns: the key whose lone tap this event completes, if any.
    public mutating func modifiersChanged(
        keyCode: UInt16, flags: UInt, time: TimeInterval, activity: InputActivity
    ) -> ModifierKey? {
        guard let key = ModifierKey.allCases.first(where: { $0.keyCode == keyCode }) else {
            // Fn, Caps Lock: the key is no longer alone.
            pending = nil
            return nil
        }

        let twinBit = key.twin.deviceBit
        let hasDeviceBits = flags & (key.deviceBit | twinBit) != 0
        // Some event sources leave the device bits out; then the shared flag is all we have.
        let isDown = hasDeviceBits ? flags & key.deviceBit != 0 : flags & key.flag != 0

        if isDown {
            let others = (Self.shift | Self.control | Self.option | Self.command) & ~key.flag | twinBit
            pending = flags & others != 0 ? nil : Pending(key: key, time: time, presses: activity.presses)
            return nil
        }

        defer { pending = nil }
        guard let pending, pending.key == key, time - pending.time <= holdLimit else { return nil }

        if activity.lastPress < pending.time {
            // Nothing has been pressed since before the key went down.
            return key
        }
        if activity.lastPress <= time {
            // Something was pressed while the key was held: a shortcut, a capital letter, a click.
            return nil
        }
        // The last press came after the release but before the release reached us (typing right
        // after the tap). It hides the time of earlier presses, so fall back to counting:
        // one press since the key went down is that late one.
        return activity.presses == pending.presses + 1 ? key : nil
    }
}
