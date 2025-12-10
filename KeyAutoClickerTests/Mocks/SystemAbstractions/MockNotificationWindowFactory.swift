//
//  MockNotificationWindowFactory.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/8/25.
//

@testable import KeyAutoClicker
import AppKit

@MainActor
final class MockNotificationWindowFactory: NotificationWindowFactory {
    var createWindowCallCount = 0
    var lastCreatedWindow: MockNotificationWindow?
    var lastContentRect: NSRect?
    var lastNotification: NotificationData?
    
    // Control what window gets returned
    var windowToReturn: MockNotificationWindow?
    
    func createWindow(contentRect: NSRect, notification: NotificationData) -> NotificationWindowProtocol {
        createWindowCallCount += 1
        lastContentRect = contentRect
        lastNotification = notification
        
        let window = windowToReturn ?? MockNotificationWindow()
        lastCreatedWindow = window
        return window
    }
}
