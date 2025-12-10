//
//  MockScreenInfo.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/8/25.
//

@testable import KeyAutoClicker
import AppKit

final class MockScreenInfo: ScreenInfo {
    var mainScreenResult: NSScreen?
    var mainScreenCallCount = 0
    
    var primaryScreenResult: NSScreen?
    var primaryScreenCallCount = 0
    
    func mainScreen() -> NSScreen? {
        mainScreenCallCount += 1
        return mainScreenResult
    }
    
    func primaryScreen() -> NSScreen? {
        primaryScreenCallCount += 1
        return primaryScreenResult
    }
    
    func reset() {
        mainScreenResult = nil
        mainScreenCallCount = 0
        primaryScreenResult = nil
        primaryScreenCallCount = 0
    }
}
