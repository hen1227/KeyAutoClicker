import XCTest
@testable import KeyAutoClicker
import AppKit

final class KeyShortcutMatchingTests: XCTestCase {
    
    func testMatchesExactModifiers() {
        let shortcut = KeyShortcut(key: "x", modifiers: [.command, .option], keyCode: 7)
        let event = createEvent(modifiers: [.command, .option], keyCode: 7)
        
        XCTAssertTrue(shortcut.matches(event: event))
    }
    
    func testFailsOnMissingModifiers() {
        let shortcut = KeyShortcut(key: "x", modifiers: [.command, .option], keyCode: 7)
        let event = createEvent(modifiers: [.command], keyCode: 7)
        
        XCTAssertFalse(shortcut.matches(event: event))
    }
    
    func testFailsOnExtraModifiers() {
        let shortcut = KeyShortcut(key: "x", modifiers: [.command, .option], keyCode: 7)
        let event = createEvent(modifiers: [.command, .option, .shift], keyCode: 7)
        
        XCTAssertFalse(shortcut.matches(event: event))
    }
    
    func testMatchesWithNumericPadNoise() {
        let shortcut = KeyShortcut(key: "x", modifiers: [.command, .option], keyCode: 7)
        
        // Simulating an event that has numericPad flag (noise)
        let event = createEvent(modifiers: [.command, .option, .numericPad], keyCode: 7)
        
        // This should still match as numericPad is noise
        XCTAssertTrue(shortcut.matches(event: event))
    }

    func testFailsWithFunctionKeyAsNoise() {
        let shortcut = KeyShortcut(key: "x", modifiers: [.command, .option], keyCode: 7)
        
        // Simulating an event that has .function flag
        let event = createEvent(modifiers: [.command, .option, .function], keyCode: 7)
        
        // This should FAIL now, because .function is significant
        XCTAssertFalse(shortcut.matches(event: event), "Should NOT match if .function is present but not in shortcut")
    }
    
    // Helper to create NSEvent
    func createEvent(modifiers: NSEvent.ModifierFlags, keyCode: UInt16) -> NSEvent {
        let cgEvent = CGEvent(keyboardEventSource: nil, virtualKey: keyCode, keyDown: true)!
        // Set flags
        var flags = CGEventFlags()
        if modifiers.contains(.command) { flags.insert(.maskCommand) }
        if modifiers.contains(.option) { flags.insert(.maskAlternate) }
        if modifiers.contains(.shift) { flags.insert(.maskShift) }
        if modifiers.contains(.control) { flags.insert(.maskControl) }
        if modifiers.contains(.numericPad) { flags.insert(.maskNumericPad) }
        if modifiers.contains(.function) { flags.insert(.maskSecondaryFn) } // Correct CGEventFlag for function
        
        cgEvent.flags = flags
        
        return NSEvent(cgEvent: cgEvent)!
    }
}
