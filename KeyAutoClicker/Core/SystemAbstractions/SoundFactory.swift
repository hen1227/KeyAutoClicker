//
//  SoundFactory.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/8/25.
//


import Foundation
import AppKit
import OSLog

/// A protocol for an object that can create sound players.
protocol SoundFactoryProtocol {
    /// Finds and creates a sound player for a given name.
    func makePlayer(named: String) -> SoundPlayerProtocol?
}


/// The production factory that creates real NSSound objects.
struct SystemSoundFactory: SoundFactoryProtocol {
    
    func makePlayer(named name: String) -> SoundPlayerProtocol? {
        // NSSound(named:) is smart enough to find all the system sounds.
        if let sound = NSSound(named: NSSound.Name(name)) {
            return sound
        }
        
        // You can optionally keep a lowercased check as a fallback
        if let sound = NSSound(named: NSSound.Name(name.lowercased())) {
            return sound
        }
        
        Logger.sound.error("SoundService: Unable to find or create an NSSound named '\(name, privacy: .public)'.")
        return nil
    }
}
