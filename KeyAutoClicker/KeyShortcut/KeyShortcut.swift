//
//  KeyShortcut.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/18/25.
//


import Foundation
import Cocoa

class KeyShortcut {

    var keyString : String = "Select Value"
    var keyCode : UInt16 = 0
    var modCode : NSEvent.ModifierFlags = NSEvent.ModifierFlags()
    
    func modsStringValue() -> String {
        var value = ""
        for mod in modToString() {
            value = value + mod + "+"
        }
        return value
    }
    
    func keyStringValue() -> String {
        return keyString.capitalized
    }
    
    func stringValue() -> String {
        if isNever {
            return "No Action"
        }
        return modsStringValue() + keyStringValue()
    }
    
    func modToString() -> [String] {
        var codes: [String] = []
        if modCode.contains(.control) {
            codes.append("⌃")
        }
        if modCode.contains(.command) {
            codes.append("⌘")
        }
        if modCode.contains(.option) {
            codes.append("⌥")
        }
        if modCode.contains(.capsLock) {
            codes.append("⇪")
        }
        if modCode.contains(.numericPad) {
            codes.append("#")
        }
        if modCode.contains(.shift) {
            codes.append("⇧")
        }
        if modCode.contains(.function) {
            codes.append("fn")
        }
        if modCode.contains(.help) {
            codes.append("(?)")
        }
//        if modCode.contains(.deviceIndependentFlagsMask) {
//            codes.append("ß")
//        }
            
        return codes
    }
    
    static func loadFrom(keyData: String, modsData:String, keyCodeData: String) -> KeyShortcut {
        print(modsData)
        let modsString = modsData.split(separator: "+", omittingEmptySubsequences: true)
        print(modsString)
        var mods = NSEvent.ModifierFlags()
        for mod in modsString {
            if mod == "⌃" { mods.insert(NSEvent.ModifierFlags.control)}
            if mod == "⌘" { mods.insert(NSEvent.ModifierFlags.command)}
            if mod == "⌥" { mods.insert(NSEvent.ModifierFlags.option)}
            if mod == "⇪" { mods.insert(NSEvent.ModifierFlags.capsLock)}
            if mod == "#" { mods.insert(NSEvent.ModifierFlags.numericPad)}
            if mod == "⇧" { mods.insert(NSEvent.ModifierFlags.shift)}
            if mod == "fn" { mods.insert(NSEvent.ModifierFlags.function)}
            if mod == "(?)" { mods.insert(NSEvent.ModifierFlags.help)}
//            if mod == "ß" { mods.insert(NSEvent.ModifierFlags.deviceIndependentFlagsMask)}

        }
        
        let keyCodeString:UInt16 = UInt16(keyCodeData) ?? 0
        
        return KeyShortcut(key: keyData, mods: mods, keyCode: keyCodeString)
    }
    
    static func from(event: NSEvent) -> KeyShortcut {
        let key = event.charactersIgnoringModifiers ?? ""
        let mods = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        let keyCode = event.keyCode
        return KeyShortcut(key: key, mods: mods, keyCode: keyCode)
    }
    
    func copy() -> KeyShortcut {
        let copy = KeyShortcut()
        copy.modCode = modCode
        copy.keyCode = keyCode
        return copy
    }
    
    init(key: String, mods: NSEvent.ModifierFlags, keyCode: UInt16){
        self.keyString = key
        self.modCode = mods
        self.keyCode = keyCode
    }
    
    init(){
        
    }
    
    func matches(event: NSEvent) -> Bool {
        guard !isNever else { return false }
        guard let chars = event.charactersIgnoringModifiers else { return false }

        let pressedKey = chars.lowercased()
        let shortcutKey = keyString.lowercased()
        let pressedMods = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        let shortcutMods = modCode.intersection(.deviceIndependentFlagsMask)

        return pressedKey == shortcutKey && pressedMods == shortcutMods && keyCode == event.keyCode
    }
}

extension KeyShortcut {
    static let never: KeyShortcut = {
        let ks = KeyShortcut()
        ks.keyString = "__never__"
        ks.keyCode = 0
        ks.modCode = []
        return ks
    }()
    
    var isNever: Bool {
        return self.keyString == "__never__"
    }
}
