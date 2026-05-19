//
//  EventPoster.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/10/25.
//

import AppKit

/// A protocol for a "dumb" event poster. Its only job is to post the specific events it's told to.
protocol EventPosterProtocol {
    func postMouseDown(at position: CGPoint, button: CGMouseButton, eventType: CGEventType, clickState: Int, flags: CGEventFlags)
    func postMouseUp(at position: CGPoint, button: CGMouseButton, eventType: CGEventType, clickState: Int, flags: CGEventFlags)

    func postKeyDown(virtualKey: CGKeyCode, flags: CGEventFlags)
    func postKeyUp(virtualKey: CGKeyCode, flags: CGEventFlags)

    /// Posts a keyDown+keyUp pair that injects `string` literally via
    /// CGEventKeyboardSetUnicodeString. Bypasses keyboard-layout translation,
    /// so non-ASCII characters and any unicode work uniformly.
    func postUnicodeString(_ string: String, flags: CGEventFlags)
}

/// The production implementation that posts real CGIEvents.
struct SystemEventPoster: EventPosterProtocol {
    
    func postMouseDown(at position: CGPoint, button: CGMouseButton, eventType: CGEventType, clickState: Int, flags: CGEventFlags) {
        let downEvent = CGEvent(
            mouseEventSource: nil,
            mouseType: eventType,
            mouseCursorPosition: position,
            mouseButton: button
        )
        downEvent?.setIntegerValueField(.mouseEventClickState, value: Int64(clickState))
        downEvent?.flags = flags
        downEvent?.post(tap: .cghidEventTap)
    }
    
    func postMouseUp(at position: CGPoint, button: CGMouseButton, eventType: CGEventType, clickState: Int, flags: CGEventFlags) {
        let upEvent = CGEvent(
            mouseEventSource: nil,
            mouseType: eventType,
            mouseCursorPosition: position,
            mouseButton: button
        )
        upEvent?.setIntegerValueField(.mouseEventClickState, value: Int64(clickState))
        upEvent?.flags = flags
        upEvent?.post(tap: .cghidEventTap)
    }
    
    func postKeyDown(virtualKey: CGKeyCode, flags: CGEventFlags) {
        let keyDown = CGEvent(
            keyboardEventSource: nil,
            virtualKey: virtualKey,
            keyDown: true
        )
        keyDown?.flags = flags
        keyDown?.post(tap: .cghidEventTap)
    }
    
    func postKeyUp(virtualKey: CGKeyCode, flags: CGEventFlags) {
        let keyUp = CGEvent(
            keyboardEventSource: nil,
            virtualKey: virtualKey,
            keyDown: false
        )
        keyUp?.flags = flags
        keyUp?.post(tap: .cghidEventTap)
    }

    func postUnicodeString(_ string: String, flags: CGEventFlags) {
        let utf16 = Array(string.utf16)
        guard !utf16.isEmpty else { return }

        let down = CGEvent(keyboardEventSource: nil, virtualKey: 0, keyDown: true)
        down?.flags = flags
        utf16.withUnsafeBufferPointer { buf in
            down?.keyboardSetUnicodeString(stringLength: buf.count, unicodeString: buf.baseAddress)
        }
        down?.post(tap: .cghidEventTap)

        let up = CGEvent(keyboardEventSource: nil, virtualKey: 0, keyDown: false)
        up?.flags = flags
        utf16.withUnsafeBufferPointer { buf in
            up?.keyboardSetUnicodeString(stringLength: buf.count, unicodeString: buf.baseAddress)
        }
        up?.post(tap: .cghidEventTap)
    }
}
