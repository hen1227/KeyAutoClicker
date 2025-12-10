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
        if isNever { return "No Action" }
        if key.isEmpty { return "Select Value" }
        
        return modifiersToString() + key.capitalized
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

