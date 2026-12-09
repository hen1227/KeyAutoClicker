//
//  Localization.swift
//  KeyAutoClicker
//
//  Created by Codex on 5/21/26.
//

import Foundation

enum SoundCatalog {
    static let noSoundID = "__none__"
    static let legacyNoSoundName = "No Sound"

    static let systemSoundIDs = [
        "Basso", "Blow", "Bottle", "Frog", "Funk",
        "Glass", "Hero", "Morse", "Ping", "Pop", "Purr",
        "Sosumi", "Submarine", "Tink"
    ]

    static let availableSoundIDs = [noSoundID] + systemSoundIDs

    static func isNoSound(_ soundID: String) -> Bool {
        soundID.isEmpty || soundID == noSoundID || soundID == legacyNoSoundName
    }

    static func normalized(_ soundID: String?) -> String {
        guard let soundID, !isNoSound(soundID) else {
            return noSoundID
        }
        return soundID
    }

    static func displayName(for soundID: String) -> String {
        if isNoSound(soundID) {
            return String(localized: "No Sound", comment: "Sound picker option meaning no sound will play.")
        }
        return soundID
    }
}

enum LocalizedFormat {
    static func decimal(_ value: Double, minFractionDigits: Int = 0, maxFractionDigits: Int = 2) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = .current
        formatter.minimumFractionDigits = minFractionDigits
        formatter.maximumFractionDigits = maxFractionDigits
        return formatter.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    static func double(from text: String) -> Double? {
        NumberFormatter.decimal.number(from: text)?.doubleValue ?? Double(text)
    }

    static func cpsValue(delayMS value: Double) -> String {
        let cps = 1000.0 / value
        let rounded = (cps * 100).rounded() / 100

        if rounded.rounded() == rounded {
            return decimal(rounded, minFractionDigits: 0, maxFractionDigits: 0)
        }

        if (rounded * 10).rounded() == rounded * 10 {
            return decimal(rounded, minFractionDigits: 1, maxFractionDigits: 1)
        }

        return decimal(rounded, minFractionDigits: 2, maxFractionDigits: 2)
    }
}
