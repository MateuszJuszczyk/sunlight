import Carbon.HIToolbox
import XCTest
@testable import Canvas

final class HotkeyTests: XCTestCase {
    /// Letting a hotkey go is what unregisters it, so nothing may keep it alive: the same keys
    /// registered again, as after a display comes or goes, would otherwise fail with -9878.
    func testAReleasedHotkeyIsNotKeptAlive() {
        weak var released: Hotkey?
        do {
            let hotkey = Hotkey(keyCode: UInt32(kVK_F19), modifiers: UInt32(cmdKey | optionKey | controlKey | shiftKey)) {}
            released = hotkey
            XCTAssertNotNil(released)
        }
        XCTAssertNil(released)
    }
}
