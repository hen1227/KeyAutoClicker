//
//  MockSoundFactory.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/8/25.
//

@testable import KeyAutoClicker
import Foundation

class MockSoundFactory: SoundFactoryProtocol {
    
    /// A dictionary of players to return when `makePlayer` is called.
    /// Key = sound name, Value = the mock player to return.
    var players: [String: SoundPlayerProtocol] = [:]
    
    var makePlayerCallCount = 0
    var lastSoundNameAttempted: String?
    
    func makePlayer(named: String) -> (any KeyAutoClicker.SoundPlayerProtocol)? {
        makePlayerCallCount += 1
        lastSoundNameAttempted = named
        return players[named]
    }
}
