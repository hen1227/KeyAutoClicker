//
//  KeyShortcut.swift
//  Soundboard
//
//  Created by Henry Abrahamsen on 8/3/22.
//

import Foundation
import Cocoa

class KeyShortcut {

    var keyCode : String = "Select Value"
    var modCode : NSEvent.ModifierFlags = NSEvent.ModifierFlags()
    
    func modsStringValue() -> String {
        var value = ""
        for mod in modToString() {
            value = value + mod + "+"
        }
        return value
    }
    
    func keyStringValue() -> String {
        return keyCode.capitalized
    }
    
    func stringValue() -> String {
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
    
    static func loadFrom(keyData: String, modsData:String) -> KeyShortcut {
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
        return KeyShortcut(key: keyData, mods: mods)
        
    }
    
    func copy() -> KeyShortcut {
        let copy = KeyShortcut()
        copy.modCode = modCode
        copy.keyCode = keyCode
        return copy
    }
    
    init(key: String, mods: NSEvent.ModifierFlags){
        keyCode = key
        modCode = mods
    }
    
    init(){
        
    }
}

class KeyShortcutView: NSView {
    
    var key = KeyShortcut()
    var button: NSButton?
    
    var isBeingSet = false
    var isCalled: (() -> Void) = ({ () in
    })
    var changedCombo: (() -> Void) = ({ () in
    })
    
    var currentKeyState: String = "Unset"
    var currentModState : NSEvent.ModifierFlags = NSEvent.ModifierFlags()
    
//    override func viewDidEndLiveResize() {
//        button?.frame = bounds
//    }
    
    override func awakeFromNib() {
        button = NSButton(title: key.stringValue(), target: self, action: #selector(buttonPressed))
        button?.bezelStyle = .smallSquare
        button?.setButtonType(.pushOnPushOff)
        button?.frame = bounds
        self.subviews.forEach { $0.removeFromSuperview() }
        addSubview(button!)
        
        button?.translatesAutoresizingMaskIntoConstraints = false
        button?.topAnchor.constraint(equalTo: self.topAnchor).isActive = true
        button?.leadingAnchor.constraint(equalTo: self.leadingAnchor).isActive = true
        button?.trailingAnchor.constraint(equalTo: self.trailingAnchor).isActive = true
        button?.bottomAnchor.constraint(equalTo: self.bottomAnchor).isActive = true
    }
    
    func keyCalled(event: NSEvent){
        if event.type == .keyUp{
            key.keyCode = event.charactersIgnoringModifiers!
            key.modCode = event.modifierFlags
            button!.title = key.stringValue()
            button!.state = .off
            isBeingSet = false
            
            changedCombo()
        }else if event.charactersIgnoringModifiers! == key.keyCode.lowercased() && event.modifierFlags.intersection(.deviceIndependentFlagsMask) == key.modCode.intersection(.deviceIndependentFlagsMask) && event.type == .keyDown{
            isCalled()
        }
    }
    
    @objc func buttonPressed(){
        if !isBeingSet {
            isBeingSet = true
            selectingKeyReaction.append(keyCalled)
        }
    }
    
    func setKey(newKey: KeyShortcut){
        activeKeyReaction.append(keyCalled)
        key = newKey
        button?.title = key.stringValue()
    }
}
