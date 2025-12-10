////
////  SequenceAction.swift
////  KeyAutoClicker
////
////  Created by Henry Abrahamsen on 10/22/25.
////
//
//import Foundation
//
//struct SequenceAction: MacroAction {
//    var id = UUID()
//    var name: String = "Sequence"
//    var description: String {
//        let actionCount = actions.count
//        let duration = totalDuration
//        let durationText = duration > 0 ? String(format: " (%.1fs)", duration) : ""
//        
//        if loopCount > 1 {
//            return "\(actionCount) actions × \(loopCount)\(durationText)"
//        } else {
//            return "\(actionCount) actions\(durationText)"
//        }
//    }
//    var type: MacroActionType { .sequence }
//
//    var actions: [TimedInputAction] = []
//    var loopCount: Int = 1
//    var playbackSpeed: Double = 1.0
//    
//    // Metadata for recorded sequences
//    var recordedAt: Date?
//    var sourceApplication: String?  // Bundle ID of the app that was active during recording
//    var screenResolution: CGSize?   // Screen resolution at recording time
//    
//    // Computed property for total duration
//    var totalDuration: TimeInterval {
//        guard !actions.isEmpty else { return 0 }
//        let lastAction = actions.max { $0.timestamp < $1.timestamp }
//        return lastAction?.timestamp ?? 0
//    }
//    
//    // Convenience initializer
//    init(actions: [TimedInputAction]) {
//        self.actions = actions
//        self.recordedAt = Date()
//    }
//    
//    // Full initializer
//    init(actions: [TimedInputAction], loopCount: Int, playbackSpeed: Double) {
//        self.actions = actions
//        self.loopCount = loopCount
//        self.playbackSpeed = playbackSpeed
//        self.recordedAt = Date()
//    }
//    
//    // Codable conformance
//    enum CodingKeys: String, CodingKey {
//        case id, name, actions, loopCount, playbackSpeed
//        case recordedAt, sourceApplication, screenResolution
//    }
//    
//    init(from decoder: Decoder) throws {
//        let container = try decoder.container(keyedBy: CodingKeys.self)
//        id = try container.decode(UUID.self, forKey: .id)
//        name = try container.decode(String.self, forKey: .name)
//        actions = try container.decode([TimedInputAction].self, forKey: .actions)
//        loopCount = try container.decode(Int.self, forKey: .loopCount)
//        playbackSpeed = try container.decode(Double.self, forKey: .playbackSpeed)
//        recordedAt = try container.decodeIfPresent(Date.self, forKey: .recordedAt)
//        sourceApplication = try container.decodeIfPresent(String.self, forKey: .sourceApplication)
//        screenResolution = try container.decodeIfPresent(CGSize.self, forKey: .screenResolution)
//    }
//    
//    func encode(to encoder: Encoder) throws {
//        var container = encoder.container(keyedBy: CodingKeys.self)
//        try container.encode(id, forKey: .id)
//        try container.encode(name, forKey: .name)
//        try container.encode(actions, forKey: .actions)
//        try container.encode(loopCount, forKey: .loopCount)
//        try container.encode(playbackSpeed, forKey: .playbackSpeed)
//        try container.encodeIfPresent(recordedAt, forKey: .recordedAt)
//        try container.encodeIfPresent(sourceApplication, forKey: .sourceApplication)
//        try container.encodeIfPresent(screenResolution, forKey: .screenResolution)
//    }
//}
