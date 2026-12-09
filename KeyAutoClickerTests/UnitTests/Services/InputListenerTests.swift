//
//  InputListenerTests.swift
//  KeyAutoClickerTests
//
//  Created by Henry Abrahamsen on 11/09/25.
//

import XCTest
import AppKit
@testable import KeyAutoClicker

@MainActor
final class InputListenerTests: XCTestCase {
    
    var sut: InputListener! // System Under Test
    
    override func setUp() {
        super.setUp()
        sut = InputListener()
    }
    
    override func tearDown() {
        sut.stop()
        sut = nil
        super.tearDown()
    }
    
    // MARK: - Registration Tests
    
    func testRegisterSingleShortcut() {
        // Given
        let shortcut = KeyShortcut(key: "a", modifiers: [.command], keyCode: 0)
        var actionCalled = false
        
        // When
        sut.register(shortcut: shortcut) {
            actionCalled = true
        }
        
        // Then
        XCTAssertEqual(sut.shortcuts.count, 1, "Should have exactly one shortcut registered")
        
        // Verify the action can be called (through direct access for testing)
        sut.shortcuts[0].1()
        XCTAssertTrue(actionCalled, "Action should be callable")
    }
    
    func testRegisterMultipleShortcuts() {
        // Given
        let shortcut1 = KeyShortcut(key: "a", modifiers: [.command], keyCode: 0)
        let shortcut2 = KeyShortcut(key: "b", modifiers: [.option], keyCode: 11)
        let shortcut3 = KeyShortcut(key: "c", modifiers: [.command, .shift], keyCode: 8)
        

        // When
        sut.register(shortcut: shortcut1) { }
        sut.register(shortcut: shortcut2) { }
        sut.register(shortcut: shortcut3) { }
        
        // Then
        XCTAssertEqual(sut.shortcuts.count, 3, "Should have three shortcuts registered")
    }
    
    func testRegisterDuplicateShortcuts() {
        // Given
        let shortcut = KeyShortcut(key: "a", modifiers: [.command], keyCode: 0)
        var firstActionCallCount = 0
        var secondActionCallCount = 0
        
        // When - Register same shortcut twice with different actions
        sut.register(shortcut: shortcut) { firstActionCallCount += 1 }
        sut.register(shortcut: shortcut) { secondActionCallCount += 1 }
        
        // Then
        XCTAssertEqual(sut.shortcuts.count, 2, "Should allow duplicate shortcuts")
        
        // Both actions should be independently callable
        sut.shortcuts[0].1()
        sut.shortcuts[1].1()
        XCTAssertEqual(firstActionCallCount, 1)
        XCTAssertEqual(secondActionCallCount, 1)
    }
    
    func testClearShortcuts() {
        // Given
        let shortcut1 = KeyShortcut(key: "a", modifiers: [.command], keyCode: 0)
        let shortcut2 = KeyShortcut(key: "b", modifiers: [.option], keyCode: 11)
        
        sut.register(shortcut: shortcut1) { }
        sut.register(shortcut: shortcut2) { }
        
        XCTAssertEqual(sut.shortcuts.count, 2, "Should have shortcuts before clear")
        
        // When
        sut.clear()
        
        // Then
        XCTAssertEqual(sut.shortcuts.count, 0, "Should have no shortcuts after clear")
    }
    
    // MARK: - Event Processing Tests
    
    func testProcessEventKeyDown() {
        // Given
        let shortcut = KeyShortcut(key: "a", modifiers: [.command], keyCode: 0)
        var actionCallCount = 0
        
        sut.register(shortcut: shortcut) {
            actionCallCount += 1
        }
        
        // Create mock event
        let event = MockNSEvent(
            type: .keyDown,
            keyCode: 0,
            charactersIgnoringModifiers: "a",
            modifierFlags: .command
        )
        
        // When
        sut.processEvent(event)
        
        // Then
        XCTAssertEqual(actionCallCount, 1, "Action should be called once for keyDown")
    }
    
    func testProcessEventKeyUpIgnored() {
        // Given
        let shortcut = KeyShortcut(key: "a", modifiers: [.command], keyCode: 0)
        var actionCallCount = 0
        
        sut.register(shortcut: shortcut) {
            actionCallCount += 1
        }
        
        // Create mock event for keyUp
        let event = MockNSEvent(
            type: .keyUp,
            keyCode: 0,
            charactersIgnoringModifiers: "a",
            modifierFlags: .command
        )
        
        // When
        sut.processEvent(event)
        
        // Then
        XCTAssertEqual(actionCallCount, 0, "Action should not be called for keyUp events")
    }
    
    func testProcessEventNoMatchingShortcut() {
        // Given
        let shortcut = KeyShortcut(key: "a", modifiers: [.command], keyCode: 0)
        var actionCallCount = 0
        
        sut.register(shortcut: shortcut) {
            actionCallCount += 1
        }
        
        // Create event that doesn't match
        let event = MockNSEvent(
            type: .keyDown,
            keyCode: 11,
            charactersIgnoringModifiers: "b",
            modifierFlags: .command
        )
        
        // When
        sut.processEvent(event)
        
        // Then
        XCTAssertEqual(actionCallCount, 0, "Action should not be called for non-matching event")
    }
    
    func testProcessEventMultipleMatchingShortcuts() {
        // Given - Register same shortcut twice
        let shortcut = KeyShortcut(key: "a", modifiers: [.command], keyCode: 0)
        var action1CallCount = 0
        var action2CallCount = 0
        
        sut.register(shortcut: shortcut) { action1CallCount += 1 }
        sut.register(shortcut: shortcut) { action2CallCount += 1 }
        
        let event = MockNSEvent(
            type: .keyDown,
            keyCode: 0,
            charactersIgnoringModifiers: "a",
            modifierFlags: .command
        )
        
        // When
        sut.processEvent(event)
        
        // Then
        XCTAssertEqual(action1CallCount, 1, "First matching action should be called")
        XCTAssertEqual(action2CallCount, 1, "Second matching action should be called")
    }
    
    // MARK: - Integration Tests with KeyShortcut
    
    func testNeverShortcutDoesNotMatch() {
        // Given
        let neverShortcut = KeyShortcut.never
        var actionCalled = false
        
        sut.register(shortcut: neverShortcut) {
            actionCalled = true
        }
        
        // Try various events
        let events = [
            MockNSEvent(type: .keyDown, keyCode: 0, charactersIgnoringModifiers: "a", modifierFlags: []),
            MockNSEvent(type: .keyDown, keyCode: 53, charactersIgnoringModifiers: "escape", modifierFlags: []),
            MockNSEvent(type: .keyDown, keyCode: 36, charactersIgnoringModifiers: "\r", modifierFlags: .command),
        ]
        
        // When
        for event in events {
            sut.processEvent(event)
        }
        
        // Then
        XCTAssertFalse(actionCalled, "Never shortcut should never trigger action")
    }
    
    func testComplexModifierCombinations() {
        // Given
        let shortcuts = [
            KeyShortcut(key: "s", modifiers: [.command, .shift], keyCode: 1),
            KeyShortcut(key: "s", modifiers: [.command, .option], keyCode: 1),
            KeyShortcut(key: "s", modifiers: [.command, .shift, .option], keyCode: 1),
            KeyShortcut(key: "s", modifiers: [.command, .shift, .option, .control], keyCode: 1),
            KeyShortcut(key: "s", modifiers: [.command, .shift, .option, .function, .numericPad], keyCode: 1),
            KeyShortcut(key: "s", modifiers: [.command], keyCode: 1)
        ]
        
        var actionCounts = [0, 0, 0, 0, 0, 0, 0]
        
        for (index, shortcut) in shortcuts.enumerated() {
            sut.register(shortcut: shortcut) {
                actionCounts[index] += 1
            }
        }
        
        // When - Test each combination
        let event1 = MockNSEvent(type: .keyDown, keyCode: 1, charactersIgnoringModifiers: "s",
                                 modifierFlags: [.command, .shift])
        let event2 = MockNSEvent(type: .keyDown, keyCode: 1, charactersIgnoringModifiers: "s",
                                 modifierFlags: [.command, .option])
        let event3 = MockNSEvent(type: .keyDown, keyCode: 1, charactersIgnoringModifiers: "s",
                                 modifierFlags: [.command, .shift, .option])
        let event4 = MockNSEvent(type: .keyDown, keyCode: 1, charactersIgnoringModifiers: "s",
                                 modifierFlags: [.command, .shift, .option, .control])
        let event5 = MockNSEvent(type: .keyDown, keyCode: 1, charactersIgnoringModifiers: "s",
                                 modifierFlags: [.command, .shift, .option, .function, .numericPad])
        let event6 = MockNSEvent(type: .keyDown, keyCode: 1, charactersIgnoringModifiers: "s",
                                 modifierFlags: .command)
        
        sut.processEvent(event1)
        sut.processEvent(event2)
        sut.processEvent(event3)
        sut.processEvent(event4)
        sut.processEvent(event5)
        sut.processEvent(event6)
        
        // Then
        XCTAssertEqual(actionCounts[0], 1, "Cmd+Shift+S should trigger once")
        XCTAssertEqual(actionCounts[1], 1, "Cmd+Option+S should trigger once")
        XCTAssertEqual(actionCounts[2], 1, "Cmd+Shift+Option+S should trigger once")
        XCTAssertEqual(actionCounts[3], 1, "Cmd+Shift+Option+Control+S should trigger once")
        XCTAssertEqual(actionCounts[4], 1, "Cmd+Shift+Option+Function+NumPad+S should trigger once")
        XCTAssertEqual(actionCounts[5], 1, "Cmd+S should trigger once")
    }
    
    // MARK: - Performance Tests
    
    func testPerformanceWithManyShortcuts() {
        // Given - Register 100 shortcuts
        for i in 0..<100 {
            let shortcut = KeyShortcut(key: String(i % 10), modifiers: [], keyCode: UInt16(i))
            sut.register(shortcut: shortcut) { }
        }
        
        let event = MockNSEvent(type: .keyDown, keyCode: 50, charactersIgnoringModifiers: "0", modifierFlags: [])
        
        // When/Then
        measure {
            for _ in 0..<1000 {
                sut.processEvent(event)
            }
        }
    }
    
    func testRapidStartStop() {
        // Test that rapid start/stop doesn't cause issues
        for _ in 0..<10 {
            sut.start()
            sut.stop()
        }
        
        // Should end in stopped state
        XCTAssertNil(sut.monitor)
        XCTAssertNil(sut.localMonitor)
    }
    
    // MARK: - Edge Cases
    
    func testEmptyCharactersIgnoringModifiers() {
        // Given
        let shortcut = KeyShortcut(key: "a", modifiers: [.command], keyCode: 0)
        var actionCalled = false
        
        sut.register(shortcut: shortcut) {
            actionCalled = true
        }
        
        // Event with nil characters
        let event = MockNSEvent(
            type: .keyDown,
            keyCode: 0,
            charactersIgnoringModifiers: nil,
            modifierFlags: .command
        )
        
        // When
        sut.processEvent(event)
        
        // Then
        XCTAssertFalse(actionCalled, "Should not match when characters is nil")
    }
    
    func testCaseInsensitiveMatching() {
        // Given
        let shortcut = KeyShortcut(key: "A", modifiers: [.command], keyCode: 0)
        var actionCalled = false
        
        sut.register(shortcut: shortcut) {
            actionCalled = true
        }
        
        // Event with lowercase 'a'
        let event = MockNSEvent(
            type: .keyDown,
            keyCode: 0,
            charactersIgnoringModifiers: "a",
            modifierFlags: .command
        )
        
        // When
        sut.processEvent(event)
        
        // Then
        XCTAssertTrue(actionCalled, "Should match case-insensitively")
    }
}
