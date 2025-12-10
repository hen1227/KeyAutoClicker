//
//  ScreenInfo.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/8/25.
//

import AppKit

/// A protocol that abstracts getting screen information
protocol ScreenInfo {
    func mainScreen() -> NSScreen?
    func primaryScreen() -> NSScreen?
}

/// Production implementation
struct SystemScreenInfo: ScreenInfo {
    func mainScreen() -> NSScreen? {
        return NSScreen.main
    }
    
    func primaryScreen() -> NSScreen? {
        // The first screen in the screens array is always the "primary" screen
        // whose bottom-left corner is (0,0) in the global display coordinate space.
        return NSScreen.screens.first
    }
}
