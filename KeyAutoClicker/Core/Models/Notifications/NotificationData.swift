//
//  NotificationData.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 10/31/25.
//

import Foundation

enum NotificationStyle: String, Codable {
    case standard
    case success
    case warning
    case error
}

struct NotificationData: Equatable {
    let id: UUID
    let title: String
    let subtitle: String?
    let metadata: NotificationMetadata?
    let style: NotificationStyle
    let duration: TimeInterval?
    let timestamp: Date
    
    init(
        id: UUID = UUID(),
        title: String,
        subtitle: String? = nil,
        metadata: NotificationMetadata? = nil,
        style: NotificationStyle = .standard,
        duration: TimeInterval? = nil,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.metadata = metadata
        self.style = style
        self.duration = duration
        self.timestamp = timestamp
    }
}
