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
    func screen(containing point: CGPoint) -> NSScreen?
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

    /// Returns the screen whose frame contains `point` in global Quartz
    /// coordinates. If no frame contains the point (e.g. cursor is on a shared
    /// edge or in an inter-monitor gap), returns the nearest screen by squared
    /// distance to its frame, so callers always get a sensible result.
    func screen(containing point: CGPoint) -> NSScreen? {
        if let direct = NSScreen.screens.first(where: { $0.frame.contains(point) }) {
            return direct
        }
        return NSScreen.screens.min { lhs, rhs in
            Self.squaredDistance(from: point, to: lhs.frame) <
            Self.squaredDistance(from: point, to: rhs.frame)
        }
    }

    private static func squaredDistance(from point: CGPoint, to rect: CGRect) -> CGFloat {
        let dx = max(rect.minX - point.x, 0, point.x - rect.maxX)
        let dy = max(rect.minY - point.y, 0, point.y - rect.maxY)
        return dx * dx + dy * dy
    }
}
