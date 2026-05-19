import XCTest
@testable import KeyAutoClicker
import AppKit

final class KeyShortcutDisplayTests: XCTestCase {
    
    func testDisplayStringUsesSymbolsForArrowKeys() {
        XCTAssertEqual(KeyShortcut(key: "\u{F700}", modifiers: [], keyCode: 126).displayString, "↑")
        XCTAssertEqual(KeyShortcut(key: "\u{F701}", modifiers: [], keyCode: 125).displayString, "↓")
        XCTAssertEqual(KeyShortcut(key: "\u{F702}", modifiers: [], keyCode: 123).displayString, "←")
        XCTAssertEqual(KeyShortcut(key: "\u{F703}", modifiers: [], keyCode: 124).displayString, "→")
    }
    
    func testDisplayStringUsesReadableNamesForDeleteAndBackspace() {
        XCTAssertEqual(KeyShortcut(key: "\u{0008}", modifiers: [], keyCode: 51).displayString, "[Backspace]")
        XCTAssertEqual(KeyShortcut(key: "\u{007F}", modifiers: [], keyCode: 51).displayString, "[Delete]")
        XCTAssertEqual(KeyShortcut(key: "\u{F728}", modifiers: [], keyCode: 117).displayString, "[Delete]")
    }
    
    func testDisplayStringUsesReadableNamesForNavigationKeys() {
        XCTAssertEqual(KeyShortcut(key: "\u{F729}", modifiers: [], keyCode: 115).displayString, "[Home]")
        XCTAssertEqual(KeyShortcut(key: "\u{F72B}", modifiers: [], keyCode: 119).displayString, "[End]")
        XCTAssertEqual(KeyShortcut(key: "\u{F72C}", modifiers: [], keyCode: 116).displayString, "[Page Up]")
        XCTAssertEqual(KeyShortcut(key: "\u{F72D}", modifiers: [], keyCode: 121).displayString, "[Page Down]")
    }
    
    func testDisplayStringUsesReadableNamesForWhitespaceAndEnterKeys() {
        XCTAssertEqual(KeyShortcut(key: "\t", modifiers: [], keyCode: 48).displayString, "[Tab]")
        XCTAssertEqual(KeyShortcut(key: "\n", modifiers: [], keyCode: 76).displayString, "[Enter]")
        XCTAssertEqual(KeyShortcut(key: "\r", modifiers: [], keyCode: 36).displayString, "[Return]")
        XCTAssertEqual(KeyShortcut(key: " ", modifiers: [], keyCode: 49).displayString, "[Space]")
    }
    
    func testDisplayStringUsesReadableNameForClearKey() {
        XCTAssertEqual(KeyShortcut(key: "\u{F739}", modifiers: [], keyCode: 71).displayString, "[Clear]")
    }
    
    func testDisplayStringFallsBackToNavigationKeyCode() {
        XCTAssertEqual(KeyShortcut(key: "Unmapped", modifiers: [.command], keyCode: 126).displayString, "⌘↑")
        XCTAssertEqual(KeyShortcut(key: "Unmapped", modifiers: [.command], keyCode: 121).displayString, "⌘[Page Down]")
        XCTAssertEqual(KeyShortcut(key: "Unmapped", modifiers: [.command], keyCode: 49).displayString, "⌘[Space]")
        XCTAssertEqual(KeyShortcut(key: "Unmapped", modifiers: [.command], keyCode: 48).displayString, "⌘[Tab]")
        XCTAssertEqual(KeyShortcut(key: "Unmapped", modifiers: [.command], keyCode: 71).displayString, "⌘[Clear]")
    }
    
    func testDisplayStringUppercasesSingleLettersRegardlessOfShift() {
        XCTAssertEqual(KeyShortcut(key: "a", modifiers: [], keyCode: 0).displayString, "A")
        XCTAssertEqual(KeyShortcut(key: "a", modifiers: [.shift, .command], keyCode: 0).displayString, "⇧⌘A")
    }
    
    func testDisplayStringDoesNotTreatCharacterCodesAsKeyCodes() {
        XCTAssertEqual(KeyShortcut(key: "u", modifiers: [], keyCode: 32).displayString, "U")
        XCTAssertEqual(KeyShortcut(key: "c", modifiers: [], keyCode: 8).displayString, "C")
    }
}
