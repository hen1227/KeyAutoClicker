//
//  TimedInputAction.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 10/26/25.
//

import Foundation

struct TimedInputAction: Codable {
    let timestamp: TimeInterval  // Time since sequence start in seconds
    let action: AnyMacroAction
    
    init(timestamp: TimeInterval, action: AnyMacroAction) {
        self.timestamp = timestamp
        self.action = action
    }
    
    // Convenience computed properties
    var delayFromStart: TimeInterval {
        timestamp
    }
    
    var description: String {
        String(
            localized: "\(LocalizedFormat.decimal(timestamp, minFractionDigits: 3, maxFractionDigits: 3))s: \(action.description)",
            comment: "Timed input action description. The first variable is seconds since sequence start."
        )
    }
}
