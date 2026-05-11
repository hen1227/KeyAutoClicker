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

    var screenContainingResult: NSScreen?
    var screenContainingCallCount = 0
    var screenContainingPoints: [CGPoint] = []
    var screenContainingHandler: ((CGPoint) -> NSScreen?)?

    func mainScreen() -> NSScreen? {
        mainScreenCallCount += 1
        return mainScreenResult
    }

    func primaryScreen() -> NSScreen? {
        primaryScreenCallCount += 1
        return primaryScreenResult
    }

    func screen(containing point: CGPoint) -> NSScreen? {
        screenContainingCallCount += 1
        screenContainingPoints.append(point)
        if let handler = screenContainingHandler {
            return handler(point)
        }
        return screenContainingResult
    }

    func reset() {
        mainScreenResult = nil
        mainScreenCallCount = 0
        primaryScreenResult = nil
        primaryScreenCallCount = 0
        screenContainingResult = nil
        screenContainingCallCount = 0
        screenContainingPoints = []
        screenContainingHandler = nil
    }
}
