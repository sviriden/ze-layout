import XCTest
@testable import ZeLayoutCore

final class TapDetectorTests: XCTestCase {
    // Flags as seen on a real keyboard: 0x100 is always set, Command is 0x100000 plus the device bit.
    let idle: UInt = 0x100
    let leftDown: UInt = 0x100108
    let rightDown: UInt = 0x100110
    let bothDown: UInt = 0x100118
    let shiftDown: UInt = 0x20102

    /// Seven presses so far, the last one at 9.0 — before every test begins at 10.0.
    let quiet = InputActivity(presses: 7, lastPress: 9.0)

    func testLeftTap() {
        var d = TapDetector()
        XCTAssertNil(d.modifiersChanged(keyCode: 55, flags: leftDown, time: 10.0, activity: quiet))
        XCTAssertEqual(d.modifiersChanged(keyCode: 55, flags: idle, time: 10.1, activity: quiet), .leftCommand)
    }

    func testRightTap() {
        var d = TapDetector()
        XCTAssertNil(d.modifiersChanged(keyCode: 54, flags: rightDown, time: 10.0, activity: quiet))
        XCTAssertEqual(d.modifiersChanged(keyCode: 54, flags: idle, time: 10.1, activity: quiet), .rightCommand)
    }

    func testShortcutIsNotATap() {
        var d = TapDetector()
        XCTAssertNil(d.modifiersChanged(keyCode: 55, flags: leftDown, time: 10.0, activity: quiet))
        // Cmd+C: a key went down at 10.05, while Command was held.
        let pressed = InputActivity(presses: 8, lastPress: 10.05)
        XCTAssertNil(d.modifiersChanged(keyCode: 55, flags: idle, time: 10.1, activity: pressed))
    }

    func testShortcutSeenLateIsNotATap() {
        var d = TapDetector()
        // The press event reaches us late: by then the C of Cmd+C is already counted.
        let pressed = InputActivity(presses: 8, lastPress: 10.02)
        XCTAssertNil(d.modifiersChanged(keyCode: 55, flags: leftDown, time: 10.0, activity: pressed))
        XCTAssertNil(d.modifiersChanged(keyCode: 55, flags: idle, time: 10.1, activity: pressed))
    }

    func testTypingRightAfterTheTap() {
        var d = TapDetector()
        XCTAssertNil(d.modifiersChanged(keyCode: 54, flags: rightDown, time: 10.0, activity: quiet))
        // The release reaches us after the next letter (pressed at 10.12) is already counted.
        let typed = InputActivity(presses: 8, lastPress: 10.12)
        XCTAssertEqual(d.modifiersChanged(keyCode: 54, flags: idle, time: 10.1, activity: typed), .rightCommand)
    }

    func testShortcutThenTypingIsNotATap() {
        var d = TapDetector()
        XCTAssertNil(d.modifiersChanged(keyCode: 55, flags: leftDown, time: 10.0, activity: quiet))
        // Cmd+V at 10.05, a letter at 10.12, release (10.1) handled after both.
        let typed = InputActivity(presses: 9, lastPress: 10.12)
        XCTAssertNil(d.modifiersChanged(keyCode: 55, flags: idle, time: 10.1, activity: typed))
    }

    func testTypingRightBeforeTheTap() {
        var d = TapDetector()
        let typed = InputActivity(presses: 8, lastPress: 9.97)
        XCTAssertNil(d.modifiersChanged(keyCode: 54, flags: rightDown, time: 10.0, activity: typed))
        XCTAssertEqual(d.modifiersChanged(keyCode: 54, flags: idle, time: 10.1, activity: typed), .rightCommand)
    }

    func testLongHoldIsNotATap() {
        var d = TapDetector(holdLimit: 0.5)
        XCTAssertNil(d.modifiersChanged(keyCode: 55, flags: leftDown, time: 10.0, activity: quiet))
        XCTAssertNil(d.modifiersChanged(keyCode: 55, flags: idle, time: 10.6, activity: quiet))
    }

    func testAnotherModifierCancels() {
        var d = TapDetector()
        XCTAssertNil(d.modifiersChanged(keyCode: 55, flags: leftDown, time: 10.0, activity: quiet))
        XCTAssertNil(d.modifiersChanged(keyCode: 56, flags: leftDown | 0x20002, time: 10.05, activity: quiet))
        XCTAssertNil(d.modifiersChanged(keyCode: 56, flags: leftDown, time: 10.1, activity: quiet))
        XCTAssertNil(d.modifiersChanged(keyCode: 55, flags: idle, time: 10.15, activity: quiet))
    }

    func testCommandPressedWithShiftHeld() {
        var d = TapDetector()
        XCTAssertNil(d.modifiersChanged(keyCode: 56, flags: shiftDown, time: 10.0, activity: quiet))
        XCTAssertNil(d.modifiersChanged(keyCode: 54, flags: shiftDown | rightDown, time: 10.1, activity: quiet))
        XCTAssertNil(d.modifiersChanged(keyCode: 54, flags: shiftDown, time: 10.2, activity: quiet))
        XCTAssertNil(d.modifiersChanged(keyCode: 56, flags: idle, time: 10.3, activity: quiet))
    }

    func testBothCommandsCancel() {
        var d = TapDetector()
        XCTAssertNil(d.modifiersChanged(keyCode: 55, flags: leftDown, time: 10.0, activity: quiet))
        XCTAssertNil(d.modifiersChanged(keyCode: 54, flags: bothDown, time: 10.05, activity: quiet))
        XCTAssertNil(d.modifiersChanged(keyCode: 55, flags: rightDown, time: 10.1, activity: quiet))
        XCTAssertNil(d.modifiersChanged(keyCode: 54, flags: idle, time: 10.15, activity: quiet))
    }

    func testTapsInARow() {
        var d = TapDetector()
        XCTAssertNil(d.modifiersChanged(keyCode: 54, flags: rightDown, time: 10.0, activity: quiet))
        XCTAssertEqual(d.modifiersChanged(keyCode: 54, flags: idle, time: 10.1, activity: quiet), .rightCommand)
        XCTAssertNil(d.modifiersChanged(keyCode: 55, flags: leftDown, time: 10.2, activity: quiet))
        XCTAssertEqual(d.modifiersChanged(keyCode: 55, flags: idle, time: 10.3, activity: quiet), .leftCommand)
    }

    func testReleaseWithoutPressIsIgnored() {
        var d = TapDetector()
        XCTAssertNil(d.modifiersChanged(keyCode: 55, flags: idle, time: 10.0, activity: quiet))
    }

    func testFlagsWithoutDeviceBits() {
        var d = TapDetector()
        XCTAssertNil(d.modifiersChanged(keyCode: 54, flags: 0x100100, time: 10.0, activity: quiet))
        XCTAssertEqual(d.modifiersChanged(keyCode: 54, flags: idle, time: 10.1, activity: quiet), .rightCommand)
    }

    func testOptionTaps() {
        var d = TapDetector()
        XCTAssertNil(d.modifiersChanged(keyCode: 58, flags: 0x80120, time: 10.0, activity: quiet))
        XCTAssertEqual(d.modifiersChanged(keyCode: 58, flags: idle, time: 10.1, activity: quiet), .leftOption)
        XCTAssertNil(d.modifiersChanged(keyCode: 61, flags: 0x80140, time: 10.2, activity: quiet))
        XCTAssertEqual(d.modifiersChanged(keyCode: 61, flags: idle, time: 10.3, activity: quiet), .rightOption)
    }

    func testControlTaps() {
        var d = TapDetector()
        XCTAssertNil(d.modifiersChanged(keyCode: 59, flags: 0x40101, time: 10.0, activity: quiet))
        XCTAssertEqual(d.modifiersChanged(keyCode: 59, flags: idle, time: 10.1, activity: quiet), .leftControl)
        XCTAssertNil(d.modifiersChanged(keyCode: 62, flags: 0x42100, time: 10.2, activity: quiet))
        XCTAssertEqual(d.modifiersChanged(keyCode: 62, flags: idle, time: 10.3, activity: quiet), .rightControl)
    }

    func testControlShortcutIsNotATap() {
        var d = TapDetector()
        XCTAssertNil(d.modifiersChanged(keyCode: 59, flags: 0x40101, time: 10.0, activity: quiet))
        let typed = InputActivity(presses: 8, lastPress: 10.05)
        XCTAssertNil(d.modifiersChanged(keyCode: 59, flags: idle, time: 10.1, activity: typed))
    }

    func testBothControlsCancel() {
        var d = TapDetector()
        XCTAssertNil(d.modifiersChanged(keyCode: 59, flags: 0x40101, time: 10.0, activity: quiet))
        XCTAssertNil(d.modifiersChanged(keyCode: 62, flags: 0x42101, time: 10.05, activity: quiet))
        XCTAssertNil(d.modifiersChanged(keyCode: 62, flags: 0x40101, time: 10.1, activity: quiet))
        XCTAssertNil(d.modifiersChanged(keyCode: 59, flags: idle, time: 10.15, activity: quiet))
    }

    func testShiftTaps() {
        var d = TapDetector()
        XCTAssertNil(d.modifiersChanged(keyCode: 56, flags: shiftDown, time: 10.0, activity: quiet))
        XCTAssertEqual(d.modifiersChanged(keyCode: 56, flags: idle, time: 10.1, activity: quiet), .leftShift)
        XCTAssertNil(d.modifiersChanged(keyCode: 60, flags: 0x20104, time: 10.2, activity: quiet))
        XCTAssertEqual(d.modifiersChanged(keyCode: 60, flags: idle, time: 10.3, activity: quiet), .rightShift)
    }

    func testCapitalLetterIsNotATap() {
        var d = TapDetector()
        XCTAssertNil(d.modifiersChanged(keyCode: 56, flags: shiftDown, time: 10.0, activity: quiet))
        let typed = InputActivity(presses: 8, lastPress: 10.05)
        XCTAssertNil(d.modifiersChanged(keyCode: 56, flags: idle, time: 10.1, activity: typed))
    }

    func testBothShiftsCancel() {
        var d = TapDetector()
        XCTAssertNil(d.modifiersChanged(keyCode: 56, flags: shiftDown, time: 10.0, activity: quiet))
        XCTAssertNil(d.modifiersChanged(keyCode: 60, flags: 0x20106, time: 10.05, activity: quiet))
        XCTAssertNil(d.modifiersChanged(keyCode: 60, flags: shiftDown, time: 10.1, activity: quiet))
        XCTAssertNil(d.modifiersChanged(keyCode: 56, flags: idle, time: 10.15, activity: quiet))
    }

    func testOptionWithCommandIsNotATap() {
        var d = TapDetector()
        XCTAssertNil(d.modifiersChanged(keyCode: 58, flags: 0x80120, time: 10.0, activity: quiet))
        XCTAssertNil(d.modifiersChanged(keyCode: 55, flags: 0x180128, time: 10.05, activity: quiet))
        XCTAssertNil(d.modifiersChanged(keyCode: 55, flags: 0x80120, time: 10.1, activity: quiet))
        XCTAssertNil(d.modifiersChanged(keyCode: 58, flags: idle, time: 10.15, activity: quiet))
    }

    func testControlCancels() {
        var d = TapDetector()
        XCTAssertNil(d.modifiersChanged(keyCode: 58, flags: 0x80120, time: 10.0, activity: quiet))
        XCTAssertNil(d.modifiersChanged(keyCode: 59, flags: 0xC0121, time: 10.05, activity: quiet))
        XCTAssertNil(d.modifiersChanged(keyCode: 59, flags: 0x80120, time: 10.1, activity: quiet))
        XCTAssertNil(d.modifiersChanged(keyCode: 58, flags: idle, time: 10.15, activity: quiet))
    }

    func testTapWithCapsLockOn() {
        var d = TapDetector()
        XCTAssertNil(d.modifiersChanged(keyCode: 54, flags: rightDown | 0x10000, time: 10.0, activity: quiet))
        XCTAssertEqual(d.modifiersChanged(keyCode: 54, flags: idle | 0x10000, time: 10.1, activity: quiet), .rightCommand)
    }
}
