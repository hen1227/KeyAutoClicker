//
//  MouseClickAction.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 10/22/25.
//

import Foundation

struct MouseClickAction: MacroAction, Equatable, Codable, Identifiable {
    var id = UUID()
    var name: String = "Mouse Click"
    var type: MacroActionType { .mouseClick }
    var icon: String {
        switch clickType {
        case .left: return "cursorarrow.click"
        case .right: return "cursorarrow.click.2"
        case .middle: return "cursorarrow.click.badge.clock"
        }
    }
    var description: String {
        let clickName = clickType.displayName
        
        if isPartialClick {
            return String(
                localized: "\(clickName) mouse down at (\(Int(exactPosition?.x ?? 0)), \(Int(exactPosition?.y ?? 0)))",
                comment: "Macro action description for a mouse-down event at an x/y coordinate."
            )
        } else if isMouseUpOnly {
            return String(
                localized: "\(clickName) mouse up at (\(Int(exactPosition?.x ?? 0)), \(Int(exactPosition?.y ?? 0)))",
                comment: "Macro action description for a mouse-up event at an x/y coordinate."
            )
        }
        
        if let pos = exactPosition {
            if clickCount > 1 {
                return String(
                    localized: "\(clickName) \(clickCount)x at (\(Int(pos.x)), \(Int(pos.y)))",
                    comment: "Macro action description for multiple mouse clicks at an x/y coordinate. Example: Left Click 2x at (100, 200)."
                )
            }
            return String(
                localized: "\(clickName) at (\(Int(pos.x)), \(Int(pos.y)))",
                comment: "Macro action description for a mouse click at an x/y coordinate."
            )
        } else if moveMouse {
            if clickCount > 1 {
                return String(
                    localized: "\(clickName) \(clickCount)x with random movement",
                    comment: "Macro action description for multiple mouse clicks with random movement."
                )
            }
            return String(
                localized: "\(clickName) with random movement",
                comment: "Macro action description for a mouse click with random movement."
            )
        } else {
            if clickCount > 1 {
                return String(
                    localized: "\(clickName) \(clickCount)x at current position",
                    comment: "Macro action description for multiple mouse clicks at the current pointer position."
                )
            }
            return String(
                localized: "\(clickName) at current position",
                comment: "Macro action description for a mouse click at the current pointer position."
            )
        }
    }

    // Click settings
    var clickType: ClickType = .left
    var clickCount: Int = 1 // 1 = single click, 2 = double click, 3 = triple click, etc.
    
    // Movement settings
    var moveMouse: Bool = false
    var moveRange: ClosedRange<Double> = -5...5
    var flipY: Bool = false
    
    // Exact position for recorded sequences
    var exactPosition: CGPoint? = nil
    
    // For drag sequences - these flags indicate partial click events
    var isPartialClick: Bool = false  // Only mouse down, no up
    var isMouseUpOnly: Bool = false    // Only mouse up, no down
    
    // MARK: - Initializers
    
    /// Default initializer - creates a simple left click at current position
    init() {
        // Uses all default values
    }
    
    /// Simple click initializer for the most common use case
    /// - Parameters:
    ///   - clickType: The type of mouse button to click (default: .left)
    ///   - clickCount: Number of clicks (1 = single, 2 = double, etc.)
    init(
        clickType: ClickType = .left,
        clickCount: Int = 1
    ) {
        self.clickType = clickType
        self.clickCount = clickCount
    }
    

    
    /// Click at exact position
    /// - Parameters:
    ///   - clickType: The type of mouse button to click
    ///   - at: The exact screen position to click
    ///   - clickCount: Number of clicks
    init(
        clickType: ClickType = .left,
        at position: CGPoint,
        clickCount: Int = 1
    ) {
        self.clickType = clickType
        self.exactPosition = position
        self.clickCount = clickCount
    }
    
    /// Click with random movement
    /// - Parameters:
    ///   - clickType: The type of mouse button to click
    ///   - moveRange: Range for random movement (e.g., -5...5)
    ///   - clickCount: Number of clicks
    init(
        clickType: ClickType = .left,
        withRandomMovement moveRange: ClosedRange<Double>,
        clickCount: Int = 1
    ) {
        self.clickType = clickType
        self.moveMouse = true
        self.moveRange = moveRange
        self.clickCount = clickCount
    }
    
    /// Mouse down only (for drag start)
    /// - Parameters:
    ///   - clickType: The type of mouse button to press
    ///   - at: Optional exact position
    static func mouseDown(
        _ clickType: ClickType = .left,
        at position: CGPoint? = nil
    ) -> MouseClickAction {
        var action = MouseClickAction()
        action.clickType = clickType
        action.exactPosition = position
        action.isPartialClick = true
        action.isMouseUpOnly = false
        return action
    }
    
    /// Mouse up only (for drag end)
    /// - Parameters:
    ///   - clickType: The type of mouse button to release
    ///   - at: Optional exact position
    static func mouseUp(
        _ clickType: ClickType = .left,
        at position: CGPoint? = nil
    ) -> MouseClickAction {
        var action = MouseClickAction()
        action.clickType = clickType
        action.exactPosition = position
        action.isPartialClick = false
        action.isMouseUpOnly = true
        return action
    }
    
    /// Full customizable initializer with all parameters
    /// - Parameters:
    ///   - clickType: The type of mouse button to click
    ///   - clickCount: Number of clicks (1 = single, 2 = double, etc.)
    ///   - holdDuration: How long to hold the button down in milliseconds
    ///   - exactPosition: Optional exact screen position to click
    ///   - moveMouse: Whether to apply random movement
    ///   - moveRange: Range for random movement if moveMouse is true
    ///   - flipY: Whether to flip Y coordinate
    ///   - isPartialClick: Only perform mouse down (no up)
    ///   - isMouseUpOnly: Only perform mouse up (no down)
    init(
        clickType: ClickType = .left,
        clickCount: Int = 1,
        exactPosition: CGPoint? = nil,
        moveMouse: Bool = false,
        moveRange: ClosedRange<Double> = -5...5,
        flipY: Bool = false,
        isPartialClick: Bool = false,
        isMouseUpOnly: Bool = false
    ) {
        self.clickType = clickType
        self.clickCount = clickCount
        self.exactPosition = exactPosition
        self.moveMouse = moveMouse
        self.moveRange = moveRange
        self.flipY = flipY
        self.isPartialClick = isPartialClick
        self.isMouseUpOnly = isMouseUpOnly
    }
    
    // MARK: - Codable
    
    enum CodingKeys: String, CodingKey {
        case id, name, clickType, clickCount
        case moveMouse, moveRange, flipY
        case exactPosition, isPartialClick, isMouseUpOnly
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? "Mouse Click"
        clickType = try container.decodeIfPresent(ClickType.self, forKey: .clickType) ?? .left
        clickCount = try container.decodeIfPresent(Int.self, forKey: .clickCount) ?? 1
        moveMouse = try container.decodeIfPresent(Bool.self, forKey: .moveMouse) ?? false
        
        // Decode moveRange properly
        if let rangeData = try? container.decode([Double].self, forKey: .moveRange),
           rangeData.count == 2,
           rangeData[0].isFinite, rangeData[1].isFinite,
           rangeData[0] <= rangeData[1] {
            moveRange = rangeData[0]...rangeData[1]
        } else {
            moveRange = -5...5
        }
        
        flipY = try container.decodeIfPresent(Bool.self, forKey: .flipY) ?? false
        exactPosition = try container.decodeIfPresent(CGPoint.self, forKey: .exactPosition)
        isPartialClick = try container.decodeIfPresent(Bool.self, forKey: .isPartialClick) ?? false
        isMouseUpOnly = try container.decodeIfPresent(Bool.self, forKey: .isMouseUpOnly) ?? false
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(clickType, forKey: .clickType)
        try container.encode(clickCount, forKey: .clickCount)
        try container.encode(moveMouse, forKey: .moveMouse)
        try container.encode([moveRange.lowerBound, moveRange.upperBound], forKey: .moveRange)
        try container.encode(flipY, forKey: .flipY)
        try container.encodeIfPresent(exactPosition, forKey: .exactPosition)
        try container.encode(isPartialClick, forKey: .isPartialClick)
        try container.encode(isMouseUpOnly, forKey: .isMouseUpOnly)
    }
}
