//
//  AppStateSoundControls.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/21/25.
//

import AppKit

// MARK: App State Sound Controls
extension AppStateViewModel {
    private static var activeSound: NSSound?

    func playSound(named name: String) {
        // Skip if user selected "No Sound"
        guard name != "No Sound", let sound = NSSound(named: name) else { return }

        // Stop current sound if one is playing
        AppStateViewModel.activeSound?.stop()

        AppStateViewModel.activeSound = sound
        sound.play()
    }
}


// MARK: - Sound Management
let availableSounds = ["No Sound", "Basso", "Blow", "Bottle", "Frog", "Funk", "Glass",
                       "Hero", "Morse", "Ping", "Pop", "Purr", "Sosumi", "Submarine", "Tink"]
