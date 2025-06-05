//
//  Macro.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/18/25.
//


// Models.swift
import SwiftUI
import Combine

// MARK: - Macro Model
/// Represents a single auto-click or key press macro
struct Macro: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String = "Untitled Macro"
    var isEnabled: Bool = true
    
    // Action type
    var action: AnyMacroAction
    
    var actionDescription: String {
        if action.base.type == .keyPress && (action.base as! KeyPressAction).simulatedKey.asKeyShortcut.isNever {
            return "No Action"
        }
        return action.description
    }
    
    // New keybinding system
    var keyShortcut: KeyShortcutCodableWrapper = .neverShortcut()
    
    // Common settings
    var delay: Double = 100 // in milliseconds
    var randomDelay: Bool = false
    var randomDelayRange: ClosedRange<Double> = 0.9...1.1 // multiplier
    
    var repeatCount: Int = 20 // -1 means indefinite.
    
    // Sound
    var soundOnClick: String = "No Sound"
    var soundOnStart: String = "No Sound"
    
    // Notifications
    var notificationPersistence: NotificationPersistence
    
    static func == (lhs: Macro, rhs: Macro) -> Bool {
        return lhs.id == rhs.id
    }
    
    init(id: UUID = UUID(), name: String, isEnabled: Bool, action: AnyMacroAction, shortcut: KeyShortcutCodableWrapper, delay: Double, randomDelay: Bool, randomDelayRange: ClosedRange<Double>, notificationPersistence: NotificationPersistence = .none, soundOnClick: String, soundOnStart: String) {
        self.id = id
        self.name = name
        self.isEnabled = isEnabled
        self.action = action
        self.keyShortcut = shortcut
        self.delay = delay
        self.randomDelay = randomDelay
        self.randomDelayRange = randomDelayRange
        
        self.soundOnClick = soundOnClick
        self.soundOnStart = soundOnStart
        
        self.notificationPersistence = notificationPersistence
    }
    
    init(action: AnyMacroAction) {
        self.id = UUID()
        self.name = "New Macro"
        self.isEnabled = true
        self.action = action
        
        self.delay = 100
        self.randomDelay = false
        self.randomDelayRange = 0.9...1.1
        
        self.soundOnStart = "No Sound"
        self.soundOnClick = "No Sound"
        
        self.notificationPersistence = .none
    }
    
    init(name: String, action: AnyMacroAction) {
        self.id = UUID()
        self.name = name
        self.isEnabled = true
        self.action = action
        self.keyShortcut = .neverShortcut()
        self.delay = 100
        self.randomDelay = false
        self.randomDelayRange = 0.9...1.1
        
        self.soundOnStart = "No Sound"
        self.soundOnClick = "No Sound"
        
        self.notificationPersistence = .none
    }

    
    static func defaultMacro() -> Macro {
        return Macro(action: AnyMacroAction(MouseClickAction()))
    }
}
