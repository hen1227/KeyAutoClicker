//
//  MockSoundService.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/7/25.
//

@testable import KeyAutoClicker
import Foundation
import Combine
import XCTest

@MainActor
final class MockSoundService: SoundServiceProtocol {
    
    // MARK: - Protocol State
    
    // You can copy the real list or use a simplified one for testing
    let availableSounds: [String] = [
        SoundCatalog.noSoundID, "Ping", "Basso", "Glass"
    ]
    
    // MARK: - Testable Properties
    
    var playSoundCallCount = 0
    var playSoundWithVolumeCallCount = 0
    var stopAllSoundsCallCount = 0
    var preloadSoundCallCount = 0
    
    var soundNamesPlayed: [String] = []

    /// Stores the last sound played, with its volume
    var lastSoundPlayed: (name: String, volume: Float?)?

    /// Stores all preloaded sounds
    var preloadedSounds = Set<String>()

    /// Optional hook invoked on every `playSound` call. Tests use this to
    /// simulate work happening during an iteration (e.g. advancing a mock
    /// monotonic clock) so the executor's target-time scheduler sees overhead.
    var onPlaySound: ((String) -> Void)?

    // MARK: - Protocol Methods

    func playSound(named soundName: String) async {
        playSoundCallCount += 1
        lastSoundPlayed = (soundName, nil)
        soundNamesPlayed.append(soundName)
        onPlaySound?(soundName)
    }

    func playSound(named soundName: String, volume: Float?) async {
        playSoundWithVolumeCallCount += 1
        lastSoundPlayed = (soundName, volume)
        soundNamesPlayed.append(soundName)
        onPlaySound?(soundName)
    }
    
    func stopAllSounds() {
        stopAllSoundsCallCount += 1
    }
    
    func preloadSound(named soundName: String) async {
        preloadSoundCallCount += 1
        preloadedSounds.insert(soundName)
    }
    
    // MARK: - Test Helper
    
    /// Call this in your test's `setUp()`
    func reset() {
        playSoundCallCount = 0
        playSoundWithVolumeCallCount = 0
        stopAllSoundsCallCount = 0
        preloadSoundCallCount = 0
        
        lastSoundPlayed = nil
        preloadedSounds.removeAll()
        soundNamesPlayed.removeAll()
        onPlaySound = nil
    }
}
