//
//  Logger+Extensions.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 12/10/25.
//

import OSLog
import Foundation

extension Logger {
    private static var subsystem = Bundle.main.bundleIdentifier ?? "KeyAutoClicker"

    /// Logs related to sound playback and management
    static let sound = Logger(subsystem: subsystem, category: "Sound")
    
    /// Logs related to macro editing and management
    static let macroEditor = Logger(subsystem: subsystem, category: "MacroEditor")
    
    /// Logs related to input recording
    static let recorder = Logger(subsystem: subsystem, category: "Recorder")
    
    /// Logs related to macro lists and general view models
    static let macroList = Logger(subsystem: subsystem, category: "MacroList")
    
    /// General application logs
    static let general = Logger(subsystem: subsystem, category: "General")
}
