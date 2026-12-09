//
//  Macro.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/18/25.
//
import SwiftUI
import Combine

// MARK: - Macro Model

/// Represents a single auto-click or key press macro
struct Macro: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String = "Untitled Macro"
    var isEnabled: Bool = true

    /// Optional user-chosen emoji used as the macro's icon and prepended to its
    /// notifications. Empty string means "no emoji" — the UI falls back to the
    /// action's SF Symbol tile.
    var emoji: String = ""

    // Action type
    var action: AnyMacroAction
    
    // New keybinding system
    var keyShortcut: KeyShortcut = .never
    
    // Common settings
    var delay: Double = 100 // in milliseconds
    var randomDelay: Bool = false
    
    // Store range as separate properties for Codable
    private var randomDelayRangeLowerBound: Double = 0.9
    private var randomDelayRangeUpperBound: Double = 1.1
    
    // Computed property for the range
    var randomDelayRange: ClosedRange<Double> {
        get {
            randomDelayRangeLowerBound...randomDelayRangeUpperBound
        }
        set {
            randomDelayRangeLowerBound = newValue.lowerBound
            randomDelayRangeUpperBound = newValue.upperBound
        }
    }
    
    var repeatCount: Int = 20 // -1 means indefinite
    
    // Sound
    var soundOnClick: String = SoundCatalog.noSoundID
    var soundOnStart: String = SoundCatalog.noSoundID
    
    // Notifications
    var notificationPersistence: NotificationPersistence = .whileRunning

    // Edge limits — failsafe that stops the macro when the cursor enters
    // a configured screen-edge or corner zone.
    var edgeLimits: EdgeLimits = .default

    // MARK: - Computed Properties
    
    var actionDescription: String {
        if action.base.type == .keyPress,
           let keyPressAction = action.base as? KeyPressAction,
           keyPressAction.simulatedKey.isNever {
            return String(localized: "No Action", comment: "Macro action description when no action has been configured.")
        }
        if action.base.type == .keySequence,
           let sequenceAction = action.base as? SequenceAction,
           sequenceAction.steps.isEmpty {
            return String(localized: "No Keys", comment: "Macro action description when a key sequence is empty.")
        }
        return action.description
    }

    /// Name with the user-chosen emoji prepended (separated by a space) when
    /// one is set. Use this for any user-facing label that should reflect the
    /// emoji — list rows, notifications, status bar entries, etc.
    var displayName: String {
        emoji.isEmpty ? name : "\(emoji) \(name)"
    }
    
    // MARK: - Initialization
    
    init(
        id: UUID = UUID(),
        name: String = String(localized: "New Macro", comment: "Default name for a newly created macro."),
        isEnabled: Bool = true,
        emoji: String = "",
        action: AnyMacroAction,
        shortcut: KeyShortcut = .never,
        delay: Double = 100,
        randomDelay: Bool = false,
        randomDelayRange: ClosedRange<Double> = 0.9...1.1,
        repeatCount: Int = 20,
        notificationPersistence: NotificationPersistence = .whileRunning,
        soundOnClick: String = SoundCatalog.noSoundID,
        soundOnStart: String = SoundCatalog.noSoundID,
        edgeLimits: EdgeLimits = .default
    ) {
        self.id = id
        self.name = name
        self.isEnabled = isEnabled
        self.emoji = emoji
        self.action = action
        self.keyShortcut = shortcut
        self.delay = delay
        self.randomDelay = randomDelay
        self.randomDelayRangeLowerBound = randomDelayRange.lowerBound
        self.randomDelayRangeUpperBound = randomDelayRange.upperBound
        self.repeatCount = repeatCount
        self.soundOnClick = SoundCatalog.normalized(soundOnClick)
        self.soundOnStart = SoundCatalog.normalized(soundOnStart)
        self.notificationPersistence = notificationPersistence
        self.edgeLimits = edgeLimits
    }
    
    init(action: AnyMacroAction) {
        self.init(
            id: UUID(),
            name: String(localized: "New Macro", comment: "Default name for a newly created macro."),
            isEnabled: true,
            action: action,
            shortcut: .never,
            delay: 100,
            randomDelay: false,
            randomDelayRange: 0.9...1.1,
            repeatCount: 20,
            notificationPersistence: .whileRunning,
            soundOnClick: SoundCatalog.noSoundID,
            soundOnStart: SoundCatalog.noSoundID
        )
    }
    
    init(name: String, action: AnyMacroAction) {
        self.init(
            id: UUID(),
            name: name,
            isEnabled: true,
            action: action,
            shortcut: .never,
            delay: 100,
            randomDelay: false,
            randomDelayRange: 0.9...1.1,
            repeatCount: 20,
            notificationPersistence: .whileRunning,
            soundOnClick: SoundCatalog.noSoundID,
            soundOnStart: SoundCatalog.noSoundID
        )
    }
    
    static func defaultMacro() -> Macro {
        return Macro(action: AnyMacroAction(MouseClickAction()))
    }
    
    // MARK: - Codable
    
    enum CodingKeys: String, CodingKey {
        case id
        case name
        case isEnabled
        case emoji
        case action
        case keyShortcut
        case delay
        case randomDelay
        case randomDelayRangeLowerBound
        case randomDelayRangeUpperBound
        case repeatCount
        case soundOnClick
        case soundOnStart
        case notificationPersistence
        case edgeLimits
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        emoji = try container.decodeIfPresent(String.self, forKey: .emoji) ?? ""
        action = try container.decode(AnyMacroAction.self, forKey: .action)
        keyShortcut = try container.decodeIfPresent(KeyShortcut.self, forKey: .keyShortcut) ?? .never
        delay = try container.decode(Double.self, forKey: .delay)
        randomDelay = try container.decodeIfPresent(Bool.self, forKey: .randomDelay) ?? false
        randomDelayRangeLowerBound = try container.decodeIfPresent(Double.self, forKey: .randomDelayRangeLowerBound) ?? 0.9
        randomDelayRangeUpperBound = try container.decodeIfPresent(Double.self, forKey: .randomDelayRangeUpperBound) ?? 1.1
        if !randomDelayRangeLowerBound.isFinite ||
            !randomDelayRangeUpperBound.isFinite ||
            randomDelayRangeLowerBound <= 0 ||
            randomDelayRangeUpperBound < randomDelayRangeLowerBound {
            randomDelayRangeLowerBound = 0.9
            randomDelayRangeUpperBound = 1.1
        }
        repeatCount = try container.decodeIfPresent(Int.self, forKey: .repeatCount) ?? 20
        // Text input is single-shot — the editor hides the repeat control for
        // text macros, so clamp on decode to keep imported/old data consistent.
        if action.base is TextInputAction {
            repeatCount = 1
        }
        soundOnClick = SoundCatalog.normalized(try container.decodeIfPresent(String.self, forKey: .soundOnClick))
        soundOnStart = SoundCatalog.normalized(try container.decodeIfPresent(String.self, forKey: .soundOnStart))
        notificationPersistence = try container.decodeIfPresent(NotificationPersistence.self, forKey: .notificationPersistence) ?? .whileRunning
        edgeLimits = try container.decodeIfPresent(EdgeLimits.self, forKey: .edgeLimits) ?? .default
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(isEnabled, forKey: .isEnabled)
        try container.encode(emoji, forKey: .emoji)
        try container.encode(action, forKey: .action)
        try container.encode(keyShortcut, forKey: .keyShortcut)
        try container.encode(delay, forKey: .delay)
        try container.encode(randomDelay, forKey: .randomDelay)
        try container.encode(randomDelayRangeLowerBound, forKey: .randomDelayRangeLowerBound)
        try container.encode(randomDelayRangeUpperBound, forKey: .randomDelayRangeUpperBound)
        try container.encode(repeatCount, forKey: .repeatCount)
        try container.encode(soundOnClick, forKey: .soundOnClick)
        try container.encode(soundOnStart, forKey: .soundOnStart)
        try container.encode(notificationPersistence, forKey: .notificationPersistence)
        try container.encode(edgeLimits, forKey: .edgeLimits)
    }
}

// MARK: - Convenience Extensions

extension Macro {
    /// Creates a copy of this macro with a new ID and modified name
    func duplicate() -> Macro {
        var copy = self
        copy.id = UUID()
        copy.name = String(localized: "\(name) Copy", comment: "Default duplicated macro name.")
        return copy
    }
    
    /// Validates if the macro is properly configured
    var isValid: Bool {
        // Check if name is not empty
        if self.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return false
        }

        // Check if delay is usable by the executor
        if !self.delay.isFinite || self.delay < 1 {
            return false
        }

        if self.repeatCount != -1 && self.repeatCount < 1 {
            return false
        }

        if randomDelay {
            if !randomDelayRangeLowerBound.isFinite ||
                !randomDelayRangeUpperBound.isFinite ||
                randomDelayRangeLowerBound <= 0 ||
                randomDelayRangeUpperBound < randomDelayRangeLowerBound {
                return false
            }
        }

        // Check if action is valid
        if self.action.base.type == .keyPress,
           let keyPressAction = self.action.base as? KeyPressAction,
           keyPressAction.simulatedKey.isNever {
            return false
        }

        if self.action.base.type == .mouseClick,
           let mouseClickAction = self.action.base as? MouseClickAction,
           mouseClickAction.clickCount < 1 {
            return false
        }

        if self.action.base.type == .mouseClick,
           !(self.action.base is MouseClickAction) {
            return false
        }

        if self.action.base.type == .keyPress,
           !(self.action.base is KeyPressAction) {
            return false
        }

        if self.action.base.type == .textInput,
           let textInputAction = self.action.base as? TextInputAction,
           textInputAction.text.isEmpty {
            return false
        }

        if self.action.base.type == .textInput,
           !(self.action.base is TextInputAction) {
            return false
        }

        if self.action.base.type == .keySequence {
            guard let sequenceAction = self.action.base as? SequenceAction,
                  sequenceAction.isValid else {
                return false
            }
        }

        return true
    }
    
    /// Returns a user-friendly description of the macro configuration
    var configurationSummary: String {
        var summary = [String]()
        
        // Action
        summary.append(String(localized: "Action: \(actionDescription)", comment: "Macro configuration summary action row."))
        
        // Shortcut
        if !keyShortcut.isNever {
            summary.append(String(localized: "Shortcut: \(keyShortcut.displayString)", comment: "Macro configuration summary shortcut row."))
        }
        
        // Delay/CPS
        if action.base.type == .keySequence {
            summary.append(String(
                localized: "Initial delay: \(LocalizedFormat.decimal(delay, maxFractionDigits: 0)) ms",
                comment: "Macro configuration summary initial delay for a key sequence."
            ))
        } else {
            let cps = 1000.0 / max(1, delay)
            summary.append(String(localized: "Speed: \(LocalizedFormat.decimal(cps, minFractionDigits: 2, maxFractionDigits: 2)) CPS", comment: "Macro configuration summary speed row. CPS means clicks per second."))
        }
        
        // Repeat
        if repeatCount == -1 {
            summary.append(String(localized: "Repeat: Infinite", comment: "Macro configuration summary repeat row for unlimited repeats."))
        } else if repeatCount == 1 {
            summary.append(String(localized: "Repeat: 1 time", comment: "Macro configuration summary repeat row for exactly one repeat."))
        } else {
            summary.append(String(localized: "Repeat: \(repeatCount) times", comment: "Macro configuration summary repeat row for a finite repeat count other than one."))
        }
        
        return summary.joined(separator: " • ")
    }
}
