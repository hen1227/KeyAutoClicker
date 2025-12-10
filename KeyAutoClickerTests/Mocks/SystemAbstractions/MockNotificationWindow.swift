//
//  MockNotificationWindow.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/8/25.
//

@testable import KeyAutoClicker
import Foundation

@MainActor
final class MockNotificationWindow: NotificationWindowProtocol {
    
    var alphaValue: CGFloat = 1.0
    
    var updateContentCallCount = 0
    var orderFrontCallCount = 0
    var orderOutCallCount = 0
    var closeCallCount = 0
    var setFrameOriginCallCount = 0
    var animatorCallCount = 0
    var setFrameCallCount = 0
    var setCompactModeCallCount = 0
    
    var lastUpdatedNotification: NotificationData?
    var lastSetFrameOrigin: NSPoint?
    var isClosed = false
    
    func updateContent(with notification: NotificationData) {
        updateContentCallCount += 1
        lastUpdatedNotification = notification
    }
    
    func orderFrontRegardless() {
        orderFrontCallCount += 1
    }
    
    func orderOut(_ sender: Any?) {
        orderOutCallCount += 1
    }
    
    func close() {
        closeCallCount += 1
        isClosed = true
    }
    
    func setFrameOrigin(_ point: NSPoint) {
        setFrameOriginCallCount += 1
        lastSetFrameOrigin = point
    }
    
    func animator() -> Self {
        animatorCallCount += 1
        return self
    }
    
    func setFrame(_ frameRect: NSRect, display displayFlag: Bool) {
        setFrameCallCount += 1
    }
    
    func setCompactMode(_ isCompact: Bool) {
        setCompactModeCallCount += 1
    }
}
