//
//  NotificationPlacementTests.swift
//  KeyAutoClickerTests
//
//  Created by Henry Abrahamsen on 11/23/25.
//

import XCTest
@testable import KeyAutoClicker

final class NotificationPlacementTests: XCTestCase {
    
    // Mock screen dimensions (1920x1080)
    let screenFrame = NSRect(x: 0, y: 0, width: 1920, height: 1080)
    let windowSize = NSSize(width: 300, height: 100)
    let spacing: CGFloat = 10
    let offset: CGFloat = 20
    
    func testTopRightPlacement() {
        let placement = NotificationPlacement.topRight
        
        // Index 0 (First item, top right)
        let pos0 = placement.calculatePosition(in: screenFrame, index: 0, windowSize: windowSize, spacing: spacing)
        // Expected X: MaxX - Width - Offset
        // Expected Y: MaxY - Height - Offset
        XCTAssertEqual(pos0.x, 1920 - 300 - 20)
        XCTAssertEqual(pos0.y, 1080 - 100 - 20)
        
        // Index 1 (Second item, below first)
        let pos1 = placement.calculatePosition(in: screenFrame, index: 1, windowSize: windowSize, spacing: spacing)
        XCTAssertEqual(pos1.x, 1920 - 300 - 20)
        XCTAssertEqual(pos1.y, 1080 - 100 - 20 - (100 + 10)) // Y shifted down by height + spacing
    }
    
    func testBottomRightPlacement() {
        let placement = NotificationPlacement.bottomRight
        
        // Index 0 (First item, bottom right)
        let pos0 = placement.calculatePosition(in: screenFrame, index: 0, windowSize: windowSize, spacing: spacing)
        XCTAssertEqual(pos0.x, 1920 - 300 - 20)
        XCTAssertEqual(pos0.y, 0 + 20)
        
        // Index 1 (Second item, above first)
        let pos1 = placement.calculatePosition(in: screenFrame, index: 1, windowSize: windowSize, spacing: spacing)
        XCTAssertEqual(pos1.x, 1920 - 300 - 20)
        XCTAssertEqual(pos1.y, 0 + 20 + (100 + 10)) // Y shifted up
    }
    
    func testGridWrapAround() {
        let placement = NotificationPlacement.topRight
        
        // Calculate how many fit in a column
        // Available height = 1080 - 40 = 1040
        // Item height = 110
        // Max rows = 1040 / 110 = 9
        
        let maxRows = 9
        
        // Index 9 (10th item) should be in the next column (to the left for topRight)
        let pos9 = placement.calculatePosition(in: screenFrame, index: 9, windowSize: windowSize, spacing: spacing)
        
        // Expected X: MaxX - Width - Offset - (Width + Spacing)
        XCTAssertEqual(pos9.x, 1920 - 300 - 20 - (300 + 10))
        
        // Expected Y: Same as Index 0 (Top)
        XCTAssertEqual(pos9.y, 1080 - 100 - 20)
    }
    
    func testTopLeftPlacement() {
        let placement = NotificationPlacement.topLeft
        
        // Index 0
        let pos0 = placement.calculatePosition(in: screenFrame, index: 0, windowSize: windowSize, spacing: spacing)
        XCTAssertEqual(pos0.x, 0 + 20)
        XCTAssertEqual(pos0.y, 1080 - 100 - 20)
        
        // Index 9 (Next column, to the right)
        let pos9 = placement.calculatePosition(in: screenFrame, index: 9, windowSize: windowSize, spacing: spacing)
        XCTAssertEqual(pos9.x, 0 + 20 + (300 + 10))
        XCTAssertEqual(pos9.y, 1080 - 100 - 20)
    }
}
