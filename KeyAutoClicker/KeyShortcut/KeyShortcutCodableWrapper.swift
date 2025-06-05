//
//  KeyShortcutCodableWrapper.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/18/25.
//

import AppKit


struct KeyShortcutCodableWrapper: Codable, Equatable {
    var key: String
    var modifiers: UInt
    var keyCode: UInt16

    var asKeyShortcut: KeyShortcut {
        KeyShortcut(key: key, mods: NSEvent.ModifierFlags(rawValue: modifiers), keyCode: keyCode)
    }

    static func from(_ ks: KeyShortcut) -> KeyShortcutCodableWrapper {
        .init(key: ks.keyString, modifiers: ks.modCode.rawValue, keyCode: ks.keyCode)
    }

    static func defaultShortcut() -> KeyShortcutCodableWrapper {
        .from(KeyShortcut(key: "a", mods: [], keyCode: 1))
    }
    
    static func neverShortcut() -> KeyShortcutCodableWrapper {
        .from(.never)
    }
}
