////
////  ScrollAction.swift
////  KeyAutoClicker
////
////  Created by Henry Abrahamsen on 10/22/25.
////
//
//import Foundation
//import AppKit
//
//struct ScrollAction: MacroAction {
//    var id = UUID()
//    var name: String = "Scroll"
//    var type: MacroActionType { .scroll }
//    var description: String {
//        var desc = "Scroll"
//        if abs(dx) > 0 && abs(dy) > 0 {
//            desc += " dx:\(Int(dx)), dy:\(Int(dy))"
//        } else if abs(dx) > 0 {
//            desc += " horizontal: \(Int(dx))"
//        } else {
//            desc += " vertical: \(Int(dy))"
//        }
//        
//        if hasPreciseScrollingDeltas {
//            desc += " (precise)"
//        }
//        
//        if !phase.isEmpty {
//            if phase.contains(.began) { desc += " [begin]" }
//            if phase.contains(.ended) { desc += " [end]" }
//        }
//        
//        if !momentumPhase.isEmpty {
//            desc += " [momentum]"
//        }
//        
//        return desc
//    }
//
//    var dx: Double
//    var dy: Double
//    var phase: NSEvent.Phase
//    var momentumPhase: NSEvent.Phase
//    var hasPreciseScrollingDeltas: Bool
//    
//    // Convenience initializer for simple scrolling
//    init(dx: Double, dy: Double) {
//        self.dx = dx
//        self.dy = dy
//        self.phase = []
//        self.momentumPhase = []
//        self.hasPreciseScrollingDeltas = false
//    }
//    
//    // Full initializer with all parameters
//    init(dx: Double, dy: Double,
//         phase: NSEvent.Phase,
//         momentumPhase: NSEvent.Phase,
//         hasPreciseScrollingDeltas: Bool) {
//        self.dx = dx
//        self.dy = dy
//        self.phase = phase
//        self.momentumPhase = momentumPhase
//        self.hasPreciseScrollingDeltas = hasPreciseScrollingDeltas
//    }
//    
//    // Codable conformance
//    enum CodingKeys: String, CodingKey {
//        case id, name, dx, dy, phase, momentumPhase, hasPreciseScrollingDeltas
//    }
//    
//    init(from decoder: Decoder) throws {
//        let container = try decoder.container(keyedBy: CodingKeys.self)
//        id = try container.decode(UUID.self, forKey: .id)
//        name = try container.decode(String.self, forKey: .name)
//        dx = try container.decode(Double.self, forKey: .dx)
//        dy = try container.decode(Double.self, forKey: .dy)
//        
//        // Decode phase as raw value, defaulting to empty if not present
//        let phaseRaw = try container.decodeIfPresent(UInt8.self, forKey: .phase) ?? 0
//        phase = NSEvent.Phase(rawValue: UInt(phaseRaw))
//        
//        let momentumPhaseRaw = try container.decodeIfPresent(UInt8.self, forKey: .momentumPhase) ?? 0
//        momentumPhase = NSEvent.Phase(rawValue: UInt(momentumPhaseRaw))
//        
//        hasPreciseScrollingDeltas = try container.decodeIfPresent(Bool.self, forKey: .hasPreciseScrollingDeltas) ?? false
//    }
//    
//    func encode(to encoder: Encoder) throws {
//        var container = encoder.container(keyedBy: CodingKeys.self)
//        try container.encode(id, forKey: .id)
//        try container.encode(name, forKey: .name)
//        try container.encode(dx, forKey: .dx)
//        try container.encode(dy, forKey: .dy)
//        try container.encode(phase.rawValue, forKey: .phase)
//        try container.encode(momentumPhase.rawValue, forKey: .momentumPhase)
//        try container.encode(hasPreciseScrollingDeltas, forKey: .hasPreciseScrollingDeltas)
//    }
//}
