////
////  MouseDragAction.swift
////  KeyAutoClicker
////
////  Created by Henry Abrahamsen on 10/22/25.
////
//
//import Foundation
//
//struct MouseDragAction: MacroAction {
//    var id = UUID()
//    var name: String = "Mouse Drag"
//    var type: MacroActionType { .mouseDrag }
//    var description: String {
//        let buttonText = button != .left ? " (\(button.description))" : ""
//        return "Drag to (\(Int(x)), \(Int(y)))\(buttonText)"
//    }
//
//    var x: Double
//    var y: Double
//    var button: DragButton  // Which button is being held during drag
//    
//    enum DragButton: String, Codable {
//        case left = "left"
//        case right = "right"
//        case middle = "middle"
//        
//        var description: String {
//            switch self {
//            case .left: return "Left"
//            case .right: return "Right"
//            case .middle: return "Middle"
//            }
//        }
//        
//        var clickType: ClickType {
//            switch self {
//            case .left: return .left
//            case .right: return .right
//            case .middle: return .middle
//            }
//        }
//    }
//    
//    // Convenience initializer for left button drag (most common)
//    init(x: Double, y: Double) {
//        self.x = x
//        self.y = y
//        self.button = .left
//    }
//    
//    // Full initializer
//    init(x: Double, y: Double, button: DragButton) {
//        self.x = x
//        self.y = y
//        self.button = button
//    }
//    
//    // Codable conformance
//    enum CodingKeys: String, CodingKey {
//        case id, name, x, y, button
//    }
//    
//    init(from decoder: Decoder) throws {
//        let container = try decoder.container(keyedBy: CodingKeys.self)
//        id = try container.decode(UUID.self, forKey: .id)
//        name = try container.decode(String.self, forKey: .name)
//        x = try container.decode(Double.self, forKey: .x)
//        y = try container.decode(Double.self, forKey: .y)
//        // Default to left button for backwards compatibility
//        button = try container.decodeIfPresent(DragButton.self, forKey: .button) ?? .left
//    }
//    
//    func encode(to encoder: Encoder) throws {
//        var container = encoder.container(keyedBy: CodingKeys.self)
//        try container.encode(id, forKey: .id)
//        try container.encode(name, forKey: .name)
//        try container.encode(x, forKey: .x)
//        try container.encode(y, forKey: .y)
//        try container.encode(button, forKey: .button)
//    }
//}
