//
//  SettingsStruct.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 10/29/25
//

import Foundation

struct SettingsStruct: Codable, Equatable {
    // General Settings
    var startWithSystem: Bool = false
    var showInMenuBar: Bool = false
    var showInDock: Bool = true
    var keepRunningOnClose: Bool = false
    
    // Notification Settings
    var useCompactNotifications: Bool = false
    var notificationPlacement: NotificationPlacement = .topRight
    
    // Sound Settings
    var playSounds: Bool = true
    var soundVolume: Double = 0.7
    
    // Shortcut Settings
    var globalStopKey: String = "Escape" // Keep for backwards compatibility
    var globalStopShortcut: KeyShortcut? // storage
    
    // Advanced Settings
    var debugMode: Bool = false
    var checkForUpdates: Bool = true
    
    // Default instance
    static let `default` = SettingsStruct()
    
    // Custom coding to handle KeyShortcut
    enum CodingKeys: String, CodingKey {
        case startWithSystem, showInMenuBar, showInDock, keepRunningOnClose, minimizeToMenuBar // minimizeToMenuBar legacy key
        case useCompactNotifications, notificationPlacement, playSounds, soundVolume
        case globalStopKey, globalStopShortcut
        case debugMode, checkForUpdates
    }
    
    private let defaultGlobalStopKey: KeyShortcut = KeyShortcut(key: "GlobalStop", modifiers: [], keyCode: 53)
    
    init() {
        // Set default global stop to Escape
        self.globalStopShortcut = defaultGlobalStopKey
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        startWithSystem = try container.decodeIfPresent(Bool.self, forKey: .startWithSystem) ?? false
        showInMenuBar = try container.decodeIfPresent(Bool.self, forKey: .showInMenuBar) ?? false
        showInDock = try container.decodeIfPresent(Bool.self, forKey: .showInDock) ?? true
        
        // Migration: Check for old key if new key missing
        if let legacyMinimize = try container.decodeIfPresent(Bool.self, forKey: .minimizeToMenuBar) {
             keepRunningOnClose = legacyMinimize
        } else {
             keepRunningOnClose = try container.decodeIfPresent(Bool.self, forKey: .keepRunningOnClose) ?? false
        }
        useCompactNotifications = try container.decodeIfPresent(Bool.self, forKey: .useCompactNotifications) ?? false
        notificationPlacement = try container.decodeIfPresent(NotificationPlacement.self, forKey: .notificationPlacement) ?? .topRight
        playSounds = try container.decodeIfPresent(Bool.self, forKey: .playSounds) ?? true
        soundVolume = try container.decodeIfPresent(Double.self, forKey: .soundVolume) ?? 0.7
        globalStopKey = try container.decodeIfPresent(String.self, forKey: .globalStopKey) ?? "Escape"
        
        // Try to decode KeyShortcut, fall back to creating from globalStopKey
        globalStopShortcut = try container.decodeIfPresent(KeyShortcut.self, forKey: .globalStopShortcut)
        
        if globalStopShortcut == nil {
             globalStopShortcut = defaultGlobalStopKey
        }
        
        debugMode = try container.decodeIfPresent(Bool.self, forKey: .debugMode) ?? false
        checkForUpdates = try container.decodeIfPresent(Bool.self, forKey: .checkForUpdates) ?? true
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        
        
        try container.encode(startWithSystem, forKey: .startWithSystem)
        try container.encode(showInMenuBar, forKey: .showInMenuBar)
        try container.encode(showInDock, forKey: .showInDock)
        try container.encode(keepRunningOnClose, forKey: .keepRunningOnClose)
        try container.encode(useCompactNotifications, forKey: .useCompactNotifications)
        try container.encode(notificationPlacement, forKey: .notificationPlacement)
        try container.encode(playSounds, forKey: .playSounds)
        try container.encode(soundVolume, forKey: .soundVolume)
        try container.encode(globalStopKey, forKey: .globalStopKey)
        try container.encodeIfPresent(globalStopShortcut, forKey: .globalStopShortcut)
        try container.encode(debugMode, forKey: .debugMode)
        try container.encode(checkForUpdates, forKey: .checkForUpdates)
    }
}

// Extension for convenient access
extension SettingsStruct {
    var effectiveGlobalStopShortcut: KeyShortcut {
        return (globalStopShortcut ?? defaultGlobalStopKey) // Default to Escape
    }
    
    mutating func setGlobalStopShortcut(_ shortcut: KeyShortcut) {
        self.globalStopShortcut = shortcut
        self.globalStopKey = shortcut.displayString // Keep string version for compatibility
    }
}
