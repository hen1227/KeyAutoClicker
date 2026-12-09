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
            return String(localized: "None", comment: "Notification persistence option: no notifications.")
        case .startAndEnd:
            return String(localized: "Start & End", comment: "Notification persistence option: show notifications when a macro starts and ends.")
        case .whileRunning:
            return String(localized: "While Running", comment: "Notification persistence option: show a notification while a macro is running.")
        }
    }
    
    var id: String {
        rawValue
    }
}
