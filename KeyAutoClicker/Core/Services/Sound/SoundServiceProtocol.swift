//
//  SoundServiceProtocol.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 10/31/25.
//

import Combine

@MainActor
protocol SoundServiceProtocol: AnyObject {
    var availableSounds: [String] { get }
    
    func playSound(named soundName: String) async
    func playSound(named soundName: String, volume: Float?) async
    func stopAllSounds()
    func preloadSound(named soundName: String) async
}
