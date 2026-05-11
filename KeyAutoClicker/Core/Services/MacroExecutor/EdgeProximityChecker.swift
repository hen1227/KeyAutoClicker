//
//  EdgeProximityChecker.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/2/26.
//

import CoreGraphics

enum EdgeProximityResult: Equatable {
    case clear
    case violated(zone: EdgeZone)
}

struct EdgeProximityChecker {
    /// Checks whether the cursor lies within the configured threshold of any
    /// enabled edge or corner of the given screen frame.
    ///
    /// `mouseLocation` and `screenFrame` must share the same coordinate space —
    /// `NSEvent.mouseLocation` and `NSScreen.frame` both use global Quartz
    /// coordinates with origin at the primary screen's bottom-left.
    ///
    /// Corners take priority over edges: when the cursor is in a corner with
    /// both component edges enabled and the corner toggle on, the corner is
    /// reported. If the corner is disabled, evaluation falls through to the
    /// first matching enabled edge.
    static func check(
        mouseLocation: CGPoint,
        screenFrame: CGRect,
        limits: EdgeLimits
    ) -> EdgeProximityResult {
        guard limits.isEnabled else { return .clear }
        let t = limits.threshold

        let nearLeft = (mouseLocation.x - screenFrame.minX) <= t
        let nearRight = (screenFrame.maxX - mouseLocation.x) <= t
        let nearBottom = (mouseLocation.y - screenFrame.minY) <= t
        let nearTop = (screenFrame.maxY - mouseLocation.y) <= t

        if nearTop && nearLeft, limits.topLeft { return .violated(zone: .topLeft) }
        if nearTop && nearRight, limits.topRight { return .violated(zone: .topRight) }
        if nearBottom && nearLeft, limits.bottomLeft { return .violated(zone: .bottomLeft) }
        if nearBottom && nearRight, limits.bottomRight { return .violated(zone: .bottomRight) }

        if nearTop, limits.top { return .violated(zone: .top) }
        if nearBottom, limits.bottom { return .violated(zone: .bottom) }
        if nearLeft, limits.left { return .violated(zone: .left) }
        if nearRight, limits.right { return .violated(zone: .right) }

        return .clear
    }
}
