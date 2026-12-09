//
//  KeyPressAction.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 10/22/25.
//

import Foundation
import AppKit

struct KeyPressAction: MacroAction, Equatable {
    var id = UUID()
    var name: String = "Key Press"
    var description: String {
        let stringValue = simulatedKey.displayString
        if stringValue == " " {
            return String(localized: "Press Space", comment: "Macro action description for pressing the space key.")
        }
        return String(localized: "Press \"\(stringValue)\"", comment: "Macro action description for pressing a keyboard key.")
    }
    
    var type: MacroActionType { .keyPress }
    var icon: String { "keyboard" }

    var keyShortcut: KeyShortcut = .never
    var simulatedKey: KeyShortcut = .never
    
    // Explicit modifier flags at the time of the key press
    // This helps ensure correct modifier state during playback
    var modifierFlags: NSEvent.ModifierFlags?
    
    // MARK: - Initializers
    
    /// Default initializer - creates an empty key press (no key set)
    init() {
        // Uses all default values
    }
    
    /// Key press from KeyShortcutCodable (for compatibility)
    /// - Parameters:
    ///   - simulatedKey: The key wrapper to simulate
    init(
        simulatedKey: KeyShortcut
    ) {
        self.simulatedKey = simulatedKey
    }
    
    /// Full customizable initializer
    /// - Parameters:
    ///   - simulatedKey: The key wrapper to simulate
    ///   - modifierFlags: Optional explicit modifier flags
    init(
        simulatedKey: KeyShortcut,
        modifierFlags: NSEvent.ModifierFlags? = nil
    ) {
        self.simulatedKey = simulatedKey
        self.modifierFlags = modifierFlags
    }
    
    // MARK: - Codable
    
    enum CodingKeys: String, CodingKey {
        case id, name, keyShortcut, simulatedKey, modifierFlags
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? "Key Press"
        keyShortcut = try container.decodeIfPresent(KeyShortcut.self, forKey: .keyShortcut) ?? .never
        simulatedKey = try container.decodeIfPresent(KeyShortcut.self, forKey: .simulatedKey) ?? .never
        
        // Decode modifier flags if present
        if let rawFlags = try container.decodeIfPresent(UInt.self, forKey: .modifierFlags) {
            modifierFlags = NSEvent.ModifierFlags(rawValue: rawFlags)
        } else {
            modifierFlags = nil
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(keyShortcut, forKey: .keyShortcut)
        try container.encode(simulatedKey, forKey: .simulatedKey)
        
        // Encode modifier flags if present
        if let flags = modifierFlags {
            try container.encode(flags.rawValue, forKey: .modifierFlags)
        }
    }
}
