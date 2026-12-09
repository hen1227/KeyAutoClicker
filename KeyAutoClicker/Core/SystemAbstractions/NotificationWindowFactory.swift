//
//  NotificationWindowProtocol.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/8/25.
//

import AppKit

/// Protocol for notification window operations
@MainActor
protocol NotificationWindowProtocol: AnyObject {
    func updateContent(with notification: NotificationData)
    func orderFrontRegardless()
    func orderOut(_ sender: Any?)
    func close()
    func setFrame(_ frameRect: NSRect, display displayFlag: Bool)
    func setFrameOrigin(_ point: NSPoint)
    func animator() -> Self
    var alphaValue: CGFloat { get set }
    func setCompactMode(_ isCompact: Bool)
}

/// Make NotificationWindow conform to the protocol
extension NotificationWindow: NotificationWindowProtocol {}

/// Factory for creating notification windows
@MainActor
protocol NotificationWindowFactory {
    func createWindow(contentRect: NSRect, notification: NotificationData) -> NotificationWindowProtocol
}

/// Production implementation
struct SystemNotificationWindowFactory: NotificationWindowFactory {
    func createWindow(contentRect: NSRect, notification: NotificationData) -> NotificationWindowProtocol {
        return NotificationWindow(contentRect: contentRect, notification: notification)
    }
}
