//
//  EdgeProximityCheckerTests.swift
//  KeyAutoClickerTests
//
//  Created by Henry Abrahamsen on 5/2/26.
//

import XCTest
@testable import KeyAutoClicker

final class EdgeProximityCheckerTests: XCTestCase {

    // Default test screen: 1440x900 with origin at (0,0).
    private let screenFrame = CGRect(x: 0, y: 0, width: 1440, height: 900)

    private func enabledLimits(threshold: Double = 5) -> EdgeLimits {
        EdgeLimits(
            isEnabled: true,
            threshold: threshold,
            topLeft: true, top: true, topRight: true,
            left: true, right: true,
            bottomLeft: true, bottom: true, bottomRight: true
        )
    }

    private func disabledZonesLimits(threshold: Double = 5) -> EdgeLimits {
        EdgeLimits(
            isEnabled: true,
            threshold: threshold,
            topLeft: false, top: false, topRight: false,
            left: false, right: false,
            bottomLeft: false, bottom: false, bottomRight: false
        )
    }

    // MARK: - Disabled

    func testCheck_disabledLimits_returnsClear() {
        var limits = enabledLimits()
        limits.isEnabled = false
        let result = EdgeProximityChecker.check(
            mouseLocation: CGPoint(x: 0, y: 900),
            screenFrame: screenFrame,
            limits: limits
        )
        XCTAssertEqual(result, .clear)
    }

    func testCheck_mouseInCenter_returnsClear() {
        let result = EdgeProximityChecker.check(
            mouseLocation: CGPoint(x: 720, y: 450),
            screenFrame: screenFrame,
            limits: enabledLimits()
        )
        XCTAssertEqual(result, .clear)
    }

    // MARK: - All 8 zones (single-zone enabled tests)

    func testCheck_mouseAtTopLeft_returnsViolated() {
        var limits = disabledZonesLimits()
        limits.topLeft = true
        let result = EdgeProximityChecker.check(
            mouseLocation: CGPoint(x: 1, y: 899),
            screenFrame: screenFrame,
            limits: limits
        )
        XCTAssertEqual(result, .violated(zone: .topLeft))
    }

    func testCheck_mouseAtTop_returnsViolated() {
        var limits = disabledZonesLimits()
        limits.top = true
        // x=720 is in middle (not near left/right), y near top
        let result = EdgeProximityChecker.check(
            mouseLocation: CGPoint(x: 720, y: 898),
            screenFrame: screenFrame,
            limits: limits
        )
        XCTAssertEqual(result, .violated(zone: .top))
    }

    func testCheck_mouseAtTopRight_returnsViolated() {
        var limits = disabledZonesLimits()
        limits.topRight = true
        let result = EdgeProximityChecker.check(
            mouseLocation: CGPoint(x: 1439, y: 899),
            screenFrame: screenFrame,
            limits: limits
        )
        XCTAssertEqual(result, .violated(zone: .topRight))
    }

    func testCheck_mouseAtLeft_returnsViolated() {
        var limits = disabledZonesLimits()
        limits.left = true
        let result = EdgeProximityChecker.check(
            mouseLocation: CGPoint(x: 2, y: 450),
            screenFrame: screenFrame,
            limits: limits
        )
        XCTAssertEqual(result, .violated(zone: .left))
    }

    func testCheck_mouseAtRight_returnsViolated() {
        var limits = disabledZonesLimits()
        limits.right = true
        let result = EdgeProximityChecker.check(
            mouseLocation: CGPoint(x: 1438, y: 450),
            screenFrame: screenFrame,
            limits: limits
        )
        XCTAssertEqual(result, .violated(zone: .right))
    }

    func testCheck_mouseAtBottomLeft_returnsViolated() {
        var limits = disabledZonesLimits()
        limits.bottomLeft = true
        let result = EdgeProximityChecker.check(
            mouseLocation: CGPoint(x: 1, y: 1),
            screenFrame: screenFrame,
            limits: limits
        )
        XCTAssertEqual(result, .violated(zone: .bottomLeft))
    }

    func testCheck_mouseAtBottom_returnsViolated() {
        var limits = disabledZonesLimits()
        limits.bottom = true
        let result = EdgeProximityChecker.check(
            mouseLocation: CGPoint(x: 720, y: 2),
            screenFrame: screenFrame,
            limits: limits
        )
        XCTAssertEqual(result, .violated(zone: .bottom))
    }

    func testCheck_mouseAtBottomRight_returnsViolated() {
        var limits = disabledZonesLimits()
        limits.bottomRight = true
        let result = EdgeProximityChecker.check(
            mouseLocation: CGPoint(x: 1439, y: 1),
            screenFrame: screenFrame,
            limits: limits
        )
        XCTAssertEqual(result, .violated(zone: .bottomRight))
    }

    // MARK: - Threshold boundary

    func testCheck_atThresholdBoundary_inclusive() {
        var limits = disabledZonesLimits(threshold: 5)
        limits.left = true
        // Exactly 5 px from left edge
        let result = EdgeProximityChecker.check(
            mouseLocation: CGPoint(x: 5, y: 450),
            screenFrame: screenFrame,
            limits: limits
        )
        XCTAssertEqual(result, .violated(zone: .left))
    }

    func testCheck_outsideThreshold_returnsClear() {
        var limits = disabledZonesLimits(threshold: 5)
        limits.left = true
        // 5.1 px from left edge — outside threshold
        let result = EdgeProximityChecker.check(
            mouseLocation: CGPoint(x: 5.1, y: 450),
            screenFrame: screenFrame,
            limits: limits
        )
        XCTAssertEqual(result, .clear)
    }

    func testCheck_zeroThreshold_onlyExactEdge() {
        var limits = disabledZonesLimits(threshold: 0)
        limits.left = true
        // Exactly on edge → violated
        XCTAssertEqual(
            EdgeProximityChecker.check(
                mouseLocation: CGPoint(x: 0, y: 450),
                screenFrame: screenFrame,
                limits: limits
            ),
            .violated(zone: .left)
        )
        // 1 px in → clear
        XCTAssertEqual(
            EdgeProximityChecker.check(
                mouseLocation: CGPoint(x: 1, y: 450),
                screenFrame: screenFrame,
                limits: limits
            ),
            .clear
        )
    }

    // MARK: - Disabled-zone behavior

    func testCheck_disabledZone_doesNotTrigger() {
        var limits = disabledZonesLimits()
        limits.bottom = true // only bottom enabled
        // Mouse is at top — top zone disabled
        let result = EdgeProximityChecker.check(
            mouseLocation: CGPoint(x: 720, y: 899),
            screenFrame: screenFrame,
            limits: limits
        )
        XCTAssertEqual(result, .clear)
    }

    // MARK: - Corner vs edge priority

    func testCheck_cornerVsEdgePriority_reportsCorner() {
        // All zones enabled, cursor in top-left corner — should report topLeft, not top or left
        let result = EdgeProximityChecker.check(
            mouseLocation: CGPoint(x: 1, y: 899),
            screenFrame: screenFrame,
            limits: enabledLimits()
        )
        XCTAssertEqual(result, .violated(zone: .topLeft))
    }

    func testCheck_cornerDisabledFallsBackToEdge() {
        var limits = enabledLimits()
        limits.topLeft = false
        // Cursor in top-left zone, corner disabled — should fall back to top edge
        // (top is checked before left in evaluation order)
        let result = EdgeProximityChecker.check(
            mouseLocation: CGPoint(x: 1, y: 899),
            screenFrame: screenFrame,
            limits: limits
        )
        XCTAssertEqual(result, .violated(zone: .top))
    }

    func testCheck_cornerAndOneEdgeDisabled_fallsBackToOtherEdge() {
        var limits = enabledLimits()
        limits.topLeft = false
        limits.top = false
        // Corner + top edge disabled — should fall back to left edge
        let result = EdgeProximityChecker.check(
            mouseLocation: CGPoint(x: 1, y: 899),
            screenFrame: screenFrame,
            limits: limits
        )
        XCTAssertEqual(result, .violated(zone: .left))
    }

    // MARK: - Multi-monitor coordinate spaces

    func testCheck_nonZeroOriginScreen_secondaryToRight() {
        // Secondary monitor positioned to the right of primary at (1440, 0)
        let secondary = CGRect(x: 1440, y: 0, width: 1440, height: 900)
        var limits = disabledZonesLimits()
        limits.left = true
        // Cursor at x=1442 (2 px from secondary's left edge)
        let result = EdgeProximityChecker.check(
            mouseLocation: CGPoint(x: 1442, y: 450),
            screenFrame: secondary,
            limits: limits
        )
        XCTAssertEqual(result, .violated(zone: .left))
    }

    func testCheck_negativeOriginScreen_secondaryToLeft() {
        // Secondary monitor positioned to the left of primary at (-1440, 0)
        let secondary = CGRect(x: -1440, y: 0, width: 1440, height: 900)
        var limits = disabledZonesLimits()
        limits.right = true
        // Cursor at x=-1 (1 px from secondary's right edge)
        let result = EdgeProximityChecker.check(
            mouseLocation: CGPoint(x: -1, y: 450),
            screenFrame: secondary,
            limits: limits
        )
        XCTAssertEqual(result, .violated(zone: .right))
    }

    func testCheck_nonZeroOriginScreen_cornerDetection() {
        let secondary = CGRect(x: 1440, y: 0, width: 1440, height: 900)
        var limits = disabledZonesLimits()
        limits.topRight = true
        // Top-right corner of secondary monitor
        let result = EdgeProximityChecker.check(
            mouseLocation: CGPoint(x: 2879, y: 899),
            screenFrame: secondary,
            limits: limits
        )
        XCTAssertEqual(result, .violated(zone: .topRight))
    }
}
