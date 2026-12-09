//
//  NotificationServiceProtocol.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 10/31/25.
//

import Combine
import Foundation

@MainActor
protocol NotificationServiceProtocol: AnyObject {
    // Observable state
    var activeNotificationsPublisher: AnyPublisher<[UUID: NotificationData], Never> { get }
    
    // Core methods
    func showPopup(
        title: String,
        subtitle: String?,
        metadata: NotificationMetadata?,
        style: NotificationStyle,
        duration: TimeInterval?,
        id: UUID
    )
    
    func dismissPopup(id: UUID) async
    func dismissAllPopups() async
    
    // Configuration
    func setPlacement(_ placement: NotificationPlacement)
    func setCompactMode(_ enabled: Bool)
    func setDefaultDuration(_ duration: TimeInterval)
}
