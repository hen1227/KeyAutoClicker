import XCTest
@testable import KeyAutoClicker
import AppKit

final class KeyShortcutDisplayTests: XCTestCase {

    func testEscapeUsesSymbolIncludingTheDefaultGlobalStopShortcut() {
        XCTAssertEqual(KeyShortcut(key: "\u{001B}", modifiers: [.command], keyCode: 53).displayString, "⌘⎋")
        XCTAssertEqual(SettingsStruct.default.effectiveGlobalStopShortcut.displayString, "⎋")
        XCTAssertEqual(KeyShortcut(key: "Escape", modifiers: [], keyCode: 53).displayString, "⎋")
    }
    
    func testDisplayStringUsesSymbolsForArrowKeys() {
        XCTAssertEqual(KeyShortcut(key: "\u{F700}", modifiers: [], keyCode: 126).displayString, "↑")
        XCTAssertEqual(KeyShortcut(key: "\u{F701}", modifiers: [], keyCode: 125).displayString, "↓")
        XCTAssertEqual(KeyShortcut(key: "\u{F702}", modifiers: [], keyCode: 123).displayString, "←")
        XCTAssertEqual(KeyShortcut(key: "\u{F703}", modifiers: [], keyCode: 124).displayString, "→")
    }
    
    func testDisplayStringUsesReadableNamesForDeleteAndBackspace() {
        let backspace = String(localized: "[Backspace]")
        let delete = String(localized: "[Delete]")
        XCTAssertEqual(KeyShortcut(key: "\u{0008}", modifiers: [], keyCode: 51).displayString, backspace)
        XCTAssertEqual(KeyShortcut(key: "\u{007F}", modifiers: [], keyCode: 51).displayString, delete)
        XCTAssertEqual(KeyShortcut(key: "\u{F728}", modifiers: [], keyCode: 117).displayString, delete)
    }
    
    func testDisplayStringUsesReadableNamesForNavigationKeys() {
        let home = String(localized: "[Home]")
        let end = String(localized: "[End]")
        let pageUp = String(localized: "[Page Up]")
        let pageDown = String(localized: "[Page Down]")
        XCTAssertEqual(KeyShortcut(key: "\u{F729}", modifiers: [], keyCode: 115).displayString, home)
        XCTAssertEqual(KeyShortcut(key: "\u{F72B}", modifiers: [], keyCode: 119).displayString, end)
        XCTAssertEqual(KeyShortcut(key: "\u{F72C}", modifiers: [], keyCode: 116).displayString, pageUp)
        XCTAssertEqual(KeyShortcut(key: "\u{F72D}", modifiers: [], keyCode: 121).displayString, pageDown)
    }
    
    func testDisplayStringUsesReadableNamesForWhitespaceAndEnterKeys() {
        let tab = String(localized: "[Tab]")
        let enter = String(localized: "[Enter]")
        let returnKey = String(localized: "[Return]")
        let space = String(localized: "[Space]")
        XCTAssertEqual(KeyShortcut(key: "\t", modifiers: [], keyCode: 48).displayString, tab)
        XCTAssertEqual(KeyShortcut(key: "\n", modifiers: [], keyCode: 76).displayString, enter)
        XCTAssertEqual(KeyShortcut(key: "\r", modifiers: [], keyCode: 36).displayString, returnKey)
        XCTAssertEqual(KeyShortcut(key: " ", modifiers: [], keyCode: 49).displayString, space)
    }
    
    func testDisplayStringUsesReadableNameForClearKey() {
        let clear = String(localized: "[Clear]")
        XCTAssertEqual(KeyShortcut(key: "\u{F739}", modifiers: [], keyCode: 71).displayString, clear)
    }
    
    func testDisplayStringFallsBackToNavigationKeyCode() {
        XCTAssertEqual(KeyShortcut(key: "Unmapped", modifiers: [.command], keyCode: 126).displayString, "⌘↑")
        XCTAssertEqual(KeyShortcut(key: "Unmapped", modifiers: [.command], keyCode: 121).displayString, "⌘\(String(localized: "[Page Down]"))")
        XCTAssertEqual(KeyShortcut(key: "Unmapped", modifiers: [.command], keyCode: 49).displayString, "⌘\(String(localized: "[Space]"))")
        XCTAssertEqual(KeyShortcut(key: "Unmapped", modifiers: [.command], keyCode: 48).displayString, "⌘\(String(localized: "[Tab]"))")
        XCTAssertEqual(KeyShortcut(key: "Unmapped", modifiers: [.command], keyCode: 71).displayString, "⌘\(String(localized: "[Clear]"))")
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
