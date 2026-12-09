//
//  MockEventPoster.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/10/25.
//

@testable import KeyAutoClicker
import Foundation
import AppKit

class MockEventPoster: EventPosterProtocol {
    struct MouseEvent {
        let position: CGPoint
        let button: CGMouseButton
        let eventType: CGEventType
        let clickState: Int
        let flags: CGEventFlags
    }
    
    struct KeyEvent {
        let virtualKey: CGKeyCode
        let flags: CGEventFlags
        let isDown: Bool
    }

    struct UnicodeEvent {
        let string: String
        let flags: CGEventFlags
    }

    private(set) var mouseDownEvents: [MouseEvent] = []
    private(set) var mouseUpEvents: [MouseEvent] = []
    private(set) var keyDownEvents: [KeyEvent] = []
    private(set) var keyUpEvents: [KeyEvent] = []
    private(set) var keyEventOrder: [KeyEvent] = []
    private(set) var unicodeEvents: [UnicodeEvent] = []
    
    func postMouseDown(at position: CGPoint, button: CGMouseButton, eventType: CGEventType, clickState: Int, flags: CGEventFlags) {
        mouseDownEvents.append(MouseEvent(position: position, button: button, eventType: eventType, clickState: clickState, flags: flags))
    }
    
    func postMouseUp(at position: CGPoint, button: CGMouseButton, eventType: CGEventType, clickState: Int, flags: CGEventFlags) {
        mouseUpEvents.append(MouseEvent(position: position, button: button, eventType: eventType, clickState: clickState, flags: flags))
    }
    
    func postKeyDown(virtualKey: CGKeyCode, flags: CGEventFlags) {
        let event = KeyEvent(virtualKey: virtualKey, flags: flags, isDown: true)
        keyDownEvents.append(event)
        keyEventOrder.append(event)
    }
    
    func postKeyUp(virtualKey: CGKeyCode, flags: CGEventFlags) {
        let event = KeyEvent(virtualKey: virtualKey, flags: flags, isDown: false)
        keyUpEvents.append(event)
        keyEventOrder.append(event)
    }

    func postUnicodeString(_ string: String, flags: CGEventFlags) {
        unicodeEvents.append(UnicodeEvent(string: string, flags: flags))
    }

    func reset() {
        mouseDownEvents = []
        mouseUpEvents = []
        keyDownEvents = []
        keyUpEvents = []
        keyEventOrder = []
        unicodeEvents = []
    }
}
