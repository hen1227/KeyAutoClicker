//
//  NotificationMetadata.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 10/31/25.
//

import Foundation

struct NotificationMetadata: Equatable {
    let cps: String?
    let keybind: String?
    let stopKeybind: String?
    let icon: String?
    
    init(
        cps: String? = nil,
        keybind: String? = nil,
        stopKeybind: String? = nil,
        icon: String? = nil
    ) {
        self.cps = cps
        self.keybind = keybind
        self.stopKeybind = stopKeybind
        self.icon = icon
    }
}
