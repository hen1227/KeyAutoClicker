//
//  MockNotificationService.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/7/25.
//

@testable import KeyAutoClicker
import Foundation
import Combine
import XCTest

@MainActor
final class MockNotificationService: NotificationServiceProtocol {
    
    // MARK: - Controllable Publisher
    
    /// Use this subject in your tests to send new notification states.
    let activeNotificationsSubject = CurrentValueSubject<[UUID: NotificationData], Never>([:])
    
    var activeNotificationsPublisher: AnyPublisher<[UUID: NotificationData], Never> {
        activeNotificationsSubject.eraseToAnyPublisher()
    }
    
    // MARK: - Testable Properties
    
    var showPopupCallCount = 0
    var dismissPopupCallCount = 0
    var dismissAllPopupsCallCount = 0
    var setPlacementCallCount = 0
    var setDefaultDurationCallCount = 0
    var setCompactModeCallCount = 0
    
    var lastShownNotification: NotificationData?
    var lastDismissedPopupID: UUID?
    var lastSetPlacement: NotificationPlacement?
    var lastSetDefaultDuration: TimeInterval?
    var lastSetCompactMode: Bool?
    
    // MARK: - Protocol Methods
    
    func showPopup(
        title: String,
        subtitle: String?,
        metadata: NotificationMetadata?,
        style: NotificationStyle,
        duration: TimeInterval?,
        id: UUID
    ) {
        showPopupCallCount += 1
        
        let notification = NotificationData(
            id: id,
            title: title,
            subtitle: subtitle,
            metadata: metadata,
            style: style,
            duration: duration
        )
        
        lastShownNotification = notification
        
        var current = activeNotificationsSubject.value
        current[id] = notification
        activeNotificationsSubject.send(current)
    }
    
    func dismissPopup(id: UUID) async {
        dismissPopupCallCount += 1
        lastDismissedPopupID = id
        
        var current = activeNotificationsSubject.value
        current.removeValue(forKey: id)
        activeNotificationsSubject.send(current)
    }
    
    func dismissAllPopups() async {
        dismissAllPopupsCallCount += 1
        activeNotificationsSubject.send([:])
    }
    
    func setPlacement(_ placement: NotificationPlacement) {
        setPlacementCallCount += 1
        lastSetPlacement = placement
    }
    
    func setDefaultDuration(_ duration: TimeInterval) {
        setDefaultDurationCallCount += 1
        lastSetDefaultDuration = duration
    }
    
    func setCompactMode(_ isCompact: Bool) {
        setCompactModeCallCount += 1
        lastSetCompactMode = isCompact
    }
    
    // MARK: - Test Helper
    
    /// Call this in test's `setUp()`
    func reset() {
        activeNotificationsSubject.send([:])
        
        showPopupCallCount = 0
        dismissPopupCallCount = 0
        dismissAllPopupsCallCount = 0
        setPlacementCallCount = 0
        setDefaultDurationCallCount = 0
        setCompactModeCallCount = 0
        
        lastShownNotification = nil
        lastDismissedPopupID = nil
        lastSetPlacement = nil
        lastSetDefaultDuration = nil
        lastSetCompactMode = nil
    }
}
