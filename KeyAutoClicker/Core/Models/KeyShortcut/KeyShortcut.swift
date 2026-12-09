//
//  KeyShortcut.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/18/25.
//

import SwiftUI
import AppKit

struct KeyShortcut: Equatable, Hashable, Codable {
    
    // MARK: - Properties
    var key: String
    var modifiers: NSEvent.ModifierFlags
    var keyCode: UInt16
    
    // MARK: - Initializers
    
    init(key: String, modifiers: NSEvent.ModifierFlags, keyCode: UInt16) {
        self.key = key
        self.modifiers = modifiers
        self.keyCode = keyCode
    }
    
    /// Default empty state
    init() {
        self.key = ""
        self.modifiers = []
        self.keyCode = 0
    }
    
    // MARK: - Logic
    
    var isNever: Bool {
        return key == "__never__"
    }
    
    static let never = KeyShortcut(key: "__never__", modifiers: [], keyCode: 0)

    /// Checks if a system event matches this shortcut
    func matches(event: NSEvent) -> Bool {
        guard !isNever else { return false }
        
        // 1. Check Key Code (Hardware Independent)
        if event.keyCode != keyCode { return false }
        
        // 2. Check Modifiers (Cleaned of device flags)
        var pressedMods = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        let savedMods = modifiers.intersection(.deviceIndependentFlagsMask)
        
        // Remove noise flags from the event unless they are explicitly part of the saved shortcut
        if !savedMods.contains(.numericPad) { pressedMods.remove(.numericPad) }
        if !savedMods.contains(.capsLock) { pressedMods.remove(.capsLock) }
        
        if pressedMods != savedMods { return false }
        
        if event.charactersIgnoringModifiers == nil { return false }
        
        return true
    }
    
    // MARK: - Hashable & Equatable
    static func == (lhs: KeyShortcut, rhs: KeyShortcut) -> Bool {
        return lhs.key == rhs.key &&
               lhs.keyCode == rhs.keyCode &&
               lhs.modifiers.intersection(.deviceIndependentFlagsMask) == rhs.modifiers.intersection(.deviceIndependentFlagsMask)
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(key)
        hasher.combine(keyCode)
        // Use the rawValue of device-independent flags for stable hashing
        let masked = modifiers.intersection(.deviceIndependentFlagsMask)
        hasher.combine(masked.rawValue)
    }
    
    // MARK: - Formatting (UI Helpers)
    
    var displayString: String {
        if isNever {
            return String(localized: "No Action", comment: "Shortcut display when no action key is configured.")
        }
        if key.isEmpty {
            return String(localized: "Select Value", comment: "Shortcut display prompting the user to choose a key.")
        }
        
        let keyString = displayKeyString()
        
        return modifiersToString() + keyString
    }
    
    private func displayKeyString() -> String {
        if let specialKeyString = Self.specialKeyDisplayString(for: key) {
            return specialKeyString
        }
        
        if let keyCodeString = Self.specialKeyCodeDisplayString(for: keyCode) {
            return keyCodeString
        }
                
        if key.count == 1, key.rangeOfCharacter(from: .letters) != nil {
            return key.uppercased()
        }
        
        return key.capitalized
    }
    
    private static func specialKeyDisplayString(for key: String) -> String? {
        switch key {
        case "\u{001B}":
            return "⎋"
        case "\t":
            return String(localized: "[Tab]", comment: "Keyboard shortcut display for the Tab key.")
        case "\n":
            return String(localized: "[Enter]", comment: "Keyboard shortcut display for the Enter key.")
        case "\r":
            return String(localized: "[Return]", comment: "Keyboard shortcut display for the Return key.")
        case "\u{F700}":
            return "↑"
        case "\u{F701}":
            return "↓"
        case "\u{F702}":
            return "←"
        case "\u{F703}":
            return "→"
        case " ":
            return String(localized: "[Space]", comment: "Keyboard shortcut display for the Space key.")
        case "\u{0008}":
            return String(localized: "[Backspace]", comment: "Keyboard shortcut display for the Backspace key.")
        case "\u{007F}", "\u{F728}":
            return String(localized: "[Delete]", comment: "Keyboard shortcut display for the Delete key.")
        case "\u{F729}":
            return String(localized: "[Home]", comment: "Keyboard shortcut display for the Home key.")
        case "\u{F72B}":
            return String(localized: "[End]", comment: "Keyboard shortcut display for the End key.")
        case "\u{F72C}":
            return String(localized: "[Page Up]", comment: "Keyboard shortcut display for the Page Up key.")
        case "\u{F72D}":
            return String(localized: "[Page Down]", comment: "Keyboard shortcut display for the Page Down key.")
        case "\u{F739}":
            return String(localized: "[Clear]", comment: "Keyboard shortcut display for the Clear key.")
        default:
            return nil
        }
    }

    private static func specialKeyCodeDisplayString(for keyCode: UInt16) -> String? {
        switch keyCode {
        case 36:
            return String(localized: "[Return]", comment: "Keyboard shortcut display for the Return key.")
        case 48:
            return String(localized: "[Tab]", comment: "Keyboard shortcut display for the Tab key.")
        case 49:
            return String(localized: "[Space]", comment: "Keyboard shortcut display for the Space key.")
        case 51, 117:
            return String(localized: "[Delete]", comment: "Keyboard shortcut display for the Delete key.")
        case 53:
            return "⎋"
        case 71:
            return String(localized: "[Clear]", comment: "Keyboard shortcut display for the Clear key.")
        case 76:
            return String(localized: "[Enter]", comment: "Keyboard shortcut display for the Enter key.")
        case 115:
            return String(localized: "[Home]", comment: "Keyboard shortcut display for the Home key.")
        case 119:
            return String(localized: "[End]", comment: "Keyboard shortcut display for the End key.")
        case 116:
            return String(localized: "[Page Up]", comment: "Keyboard shortcut display for the Page Up key.")
        case 121:
            return String(localized: "[Page Down]", comment: "Keyboard shortcut display for the Page Down key.")
        case 123:
            return "←"
        case 124:
            return "→"
        case 125:
            return "↓"
        case 126:
            return "↑"
        default:
            return nil
        }
    }
    
    private func modifiersToString() -> String {
        var symbols: [String] = []
        if modifiers.contains(.control) { symbols.append("⌃") }
        if modifiers.contains(.option) { symbols.append("⌥") }
        if modifiers.contains(.shift) { symbols.append("⇧") }
        if modifiers.contains(.command) { symbols.append("⌘") }
        if modifiers.contains(.capsLock) { symbols.append("⇪") }
        if modifiers.contains(.numericPad) { symbols.append("#") }
        if modifiers.contains(.function) { symbols.append("fn") }
        
        return symbols.joined(separator: "") // No extra spaces or + signs usually looks cleaner on Mac
    }
    
    // MARK: - Static Factories
    
    static func from(event: NSEvent) -> KeyShortcut {
        return KeyShortcut(
            key: event.charactersIgnoringModifiers ?? "",
            modifiers: event.modifierFlags.intersection(.deviceIndependentFlagsMask),
            keyCode: event.keyCode
        )
    }

    // MARK: - Codable Implementation
    // We strictly define coding keys to match your previous wrapper format.
    // This allows you to delete the Wrapper file but keep your JSON format identical.
    
    enum CodingKeys: String, CodingKey {
        case key
        case modifiers // Maps to 'modifiers' in JSON, 'modifiers' property here
        case keyCode
    }
    
    // Custom Encode (Optional, but ensures modifiers saves as Int)
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(key, forKey: .key)
        try container.encode(modifiers.rawValue, forKey: .modifiers) // Save UInt
        try container.encode(keyCode, forKey: .keyCode)
    }
    
    // Custom Decode
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.key = try container.decode(String.self, forKey: .key)
        self.keyCode = try container.decode(UInt16.self, forKey: .keyCode)
        
        // Decode the raw UInt and convert back to ModifierFlags
        let modRaw = try container.decode(UInt.self, forKey: .modifiers)
        self.modifiers = NSEvent.ModifierFlags(rawValue: modRaw)
    }
}
