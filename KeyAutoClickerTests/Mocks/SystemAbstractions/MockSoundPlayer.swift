//
//  MockSoundPlayer.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/8/25.
//

@testable import KeyAutoClicker
import Foundation

/// A mock player we can inspect in tests.
class MockSoundPlayer: SoundPlayerProtocol {
    var volume: Float = 0.0
    var playCallCount = 0
    var stopCallCount = 0
    
    func startPlaying() {
        playCallCount += 1
    }
    
    func stopPlaying() {
        stopCallCount += 1
    }
}
