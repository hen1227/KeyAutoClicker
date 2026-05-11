//
//  SoundService.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 10/31/25.
//

import AppKit
import Combine
import OSLog

@MainActor
final class SoundService: ObservableObject, SoundServiceProtocol {

    private let settingsService: SettingsServiceProtocol
    // --- INJECTED DEPENDENCY ---
    private let soundFactory: SoundFactoryProtocol
    private let clock: MonotonicClock

    // MARK: - Public Properties

    let availableSounds = [
        "No Sound", "Basso", "Blow", "Bottle", "Frog", "Funk",
        "Glass", "Hero", "Morse", "Ping", "Pop", "Purr",
        "Sosumi", "Submarine", "Tink"
    ]

    /// Minimum interval between sound playbacks (≈ 13.3 Hz cap). Above this rate
    /// each new `play()` would cut off the previous one before it became audible;
    /// throttling produces audible click feedback even at high CPS macros.
    static let throttleIntervalNanos: UInt64 = 75_000_000

    // MARK: - Private Properties

    // --- TYPES ARE NOW PROTOCOLS ---
    private var soundCache: [String: SoundPlayerProtocol] = [:]
    private var currentlyPlayingSound: SoundPlayerProtocol?
    private var lastPlayedAtNanos: UInt64 = 0

    // MARK: - Initialization

    init(
        settingsService: SettingsServiceProtocol,
        soundFactory: SoundFactoryProtocol = SystemSoundFactory(),
        clock: MonotonicClock = SystemMonotonicClock()
    ) {
        self.settingsService = settingsService
        self.soundFactory = soundFactory
        self.clock = clock
        preloadCommonSounds()
    }
    
    // MARK: - Public Methods
    
    func playSound(named soundName: String) async {
        await playSound(named: soundName, volume: nil)
    }
    
    func playSound(named soundName: String, volume customVolume: Float?) async {
        // Determine final volume
        // This logic is now correct: it respects customVolume even if global is 0
        let resolvedVolume = customVolume ?? Float(settingsService.settings.soundVolume)

        // Check if we should play
        guard resolvedVolume > 0, soundName != "No Sound", !soundName.isEmpty else {
            return
        }

        // Throttle: cap playbacks at ~16.7 Hz so rapid-fire macros (e.g. 30 CPS)
        // produce audible feedback instead of starting+stopping each sound
        // before it can be heard. Skip entirely — don't even stop the previous
        // sound — so a long-running sample isn't cut short by a throttled call.
        let nowNanos = clock.now()
        if nowNanos &- lastPlayedAtNanos < Self.throttleIntervalNanos {
            return
        }

        // Stop currently playing sound
        currentlyPlayingSound?.stopPlaying()

        // Find or create the sound player
        let soundToPlay: SoundPlayerProtocol?
        if let cachedSound = soundCache[soundName] {
            soundToPlay = cachedSound
        } else {
            // Use the factory to create the sound
            soundToPlay = soundFactory.makePlayer(named: soundName)
            if let newSound = soundToPlay {
                soundCache[soundName] = newSound // Add to cache
            }
        }

        // Play the sound
        guard var sound = soundToPlay else {
            Logger.sound.error("Sound not found: \(soundName, privacy: .public)")
            return
        }

        sound.volume = resolvedVolume
        sound.startPlaying()
        currentlyPlayingSound = sound
        lastPlayedAtNanos = nowNanos
    }
    
    func stopAllSounds() {
        currentlyPlayingSound?.stopPlaying()
        currentlyPlayingSound = nil
    }
    
    func preloadSound(named soundName: String) async {
        // No async/await or MainActor.run needed, factory is synchronous
        guard soundName != "No Sound", soundCache[soundName] == nil else {
            return
        }
        
        // Ask the factory to make the sound and cache it
        if let sound = soundFactory.makePlayer(named: soundName) {
            soundCache[soundName] = sound
        }
    }

    
    // MARK: - Private Methods
    
    private func preloadCommonSounds() {
        // No Task needed, this is all synchronous
        let commonSounds = ["Pop", "Ping", "Tink"]
        for sound in commonSounds {
            // Use the public async method to preload
            Task {
                await preloadSound(named: sound)
            }
        }
    }
}

// MARK: - Convenience Methods
extension SoundService {
    func playStartSound(for macro: Macro) async {
        await playSound(named: macro.soundOnStart)
    }
    
    func playClickSound(for macro: Macro) async {
        await playSound(named: macro.soundOnClick)
    }
    
    func playSuccessSound() async {
        await playSound(named: "Glass")
    }
    
    func playErrorSound() async {
        await playSound(named: "Basso")
    }
    
    func playNotificationSound() async {
        await playSound(named: "Ping")
    }
}
