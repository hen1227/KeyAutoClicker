//
//  MockInputListener.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/7/25.
//

@testable import KeyAutoClicker
import AppKit
import Foundation
import XCTest

@MainActor
final class MockInputListener: InputListenerProtocol {
    
    // MARK: - Testable Properties
    
    /// Stores the registered shortcuts for inspection.
    var registeredShortcuts: [(shortcut: KeyShortcut, action: () -> Void)] = []
    
    var registerCallCount = 0
    var clearCallCount = 0
    var startCallCount = 0
    var stopCallCount = 0
    var processEventCallCount = 0
    
    var lastProcessedEvent: NSEvent?

    // MARK: - Protocol Methods
    
    func register(shortcut: KeyShortcut, action: @escaping () -> Void) {
        registerCallCount += 1
        registeredShortcuts.append((shortcut, action))
    }
    
    func clear() {
        clearCallCount += 1
        registeredShortcuts.removeAll()
    }
    
    func start() {
        startCallCount += 1
    }
    
    func stop() {
        stopCallCount += 1
    }
    
    func processEvent(_ event: NSEvent) {
        processEventCallCount += 1
        lastProcessedEvent = event
        
        // Simulate the real behavior: check and run matching shortcuts
        for (shortcut, action) in registeredShortcuts {
            if shortcut.matches(event: event) {
                action()
            }
        }
    }
    
    // MARK: - Test Helpers
    
    /// Simulates a matching key event for a given shortcut.
    /// This finds the registered action and executes it.
    /// Returns true if a matching action was found and run.
    @discardableResult
    func simulateShortcutAction(matching shortcut: KeyShortcut) -> Bool {
        var actionWasRun = false
        for (registeredShortcut, action) in registeredShortcuts {
            if registeredShortcut == shortcut {
                action()
                actionWasRun = true
            }
        }
        return actionWasRun
    }
    
    /// Call this in your test's `setUp()`
    func reset() {
        registeredShortcuts.removeAll()
        registerCallCount = 0
        clearCallCount = 0
        startCallCount = 0
        stopCallCount = 0
        processEventCallCount = 0
        lastProcessedEvent = nil
    }
}
