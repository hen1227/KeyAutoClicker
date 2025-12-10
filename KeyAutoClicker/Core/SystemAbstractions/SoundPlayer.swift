//
//  SoundPlayer.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/8/25.
//

import Foundation
import AppKit

/// A simple protocol that abstracts the parts of NSSound we need to test.
protocol SoundPlayerProtocol {
    /// The volume, from 0.0 (silent) to 1.0 (full).
    var volume: Float { get set }
    
    /// Plays the sound.
    func startPlaying()
    
    /// Stops the sound.
    func stopPlaying()
}

/// Make the "real" NSSound class conform to our protocol.
/// No extra code is needed since NSSound already implements these.
extension NSSound: SoundPlayerProtocol {
    public func startPlaying() {
        // Call the real NSSound.play() method and discard the Bool
        _ = self.play()
    }
        
        // Implement the protocol's 'stopPlaying()'
    public func stopPlaying() {
        // Call the real NSSound.stop() method and discard the Bool
        _ = self.stop()
    }
}
