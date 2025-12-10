//
//  NotificationPersistence.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 10/31/25.
//

enum NotificationPersistence: String, Codable, CaseIterable, Identifiable {
    case none = "none"
    case startAndEnd = "startAndEnd"
    case whileRunning = "whileRunning"
    
    var displayName: String {
        switch self {
        case .none:
            return "None"
        case .startAndEnd:
            return "Start & End"
        case .whileRunning:
            return "While Running"
        }
    }
    
    var id: String {
        switch self {
        case .none:
            return "None"
        case .startAndEnd:
            return "Start & End"
        case .whileRunning:
            return "While Running"
        }
    }
}
