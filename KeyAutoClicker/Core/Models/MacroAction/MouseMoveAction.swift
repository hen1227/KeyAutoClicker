////
////  MouseMoveAction.swift
////  KeyAutoClicker
////
////  Created by Henry Abrahamsen on 10/22/25.
////
//
//import Foundation
//
//struct MouseMoveAction: MacroAction {
//    var id = UUID()
//    var name: String = "Mouse Move"
//    var type: MacroActionType { .mouseMove }
//    var description: String {
//        if isRelative {
//            return "Move by (\(Int(x)), \(Int(y)))"
//        } else {
//            return "Move to (\(Int(x)), \(Int(y)))"
//        }
//    }
//
//    var x: Double
//    var y: Double
//    var isRelative: Bool = false  // If true, x/y are offsets from current position
//    
//    // Convenience initializer for absolute movement
//    init(x: Double, y: Double) {
//        self.x = x
//        self.y = y
//        self.isRelative = false
//    }
//    
//    // Full initializer
//    init(x: Double, y: Double, isRelative: Bool) {
//        self.x = x
//        self.y = y
//        self.isRelative = isRelative
//    }
//    
//    // Codable conformance
//    enum CodingKeys: String, CodingKey {
//        case id, name, x, y, isRelative
//    }
//    
//    init(from decoder: Decoder) throws {
//        let container = try decoder.container(keyedBy: CodingKeys.self)
//        id = try container.decode(UUID.self, forKey: .id)
//        name = try container.decode(String.self, forKey: .name)
//        x = try container.decode(Double.self, forKey: .x)
//        y = try container.decode(Double.self, forKey: .y)
//        isRelative = try container.decodeIfPresent(Bool.self, forKey: .isRelative) ?? false
//    }
//    
//    func encode(to encoder: Encoder) throws {
//        var container = encoder.container(keyedBy: CodingKeys.self)
//        try container.encode(id, forKey: .id)
//        try container.encode(name, forKey: .name)
//        try container.encode(x, forKey: .x)
//        try container.encode(y, forKey: .y)
//        try container.encode(isRelative, forKey: .isRelative)
//    }
//}
