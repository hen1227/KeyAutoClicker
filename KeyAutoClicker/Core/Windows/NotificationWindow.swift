//
//  NotificationWindow.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 10/31/25.
//

import SwiftUI
import AppKit

final class NotificationWindow: NSPanel {
    private var hostingView: NSHostingView<NotificationPopupView>?
    private let notificationID: UUID
    private var isCompact: Bool = false
    
    init(contentRect: NSRect, notification: NotificationData) {
        self.notificationID = notification.id
        
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        
        setupWindow()
        setContent(notification)
    }
    
    private func setupWindow() {
        isReleasedWhenClosed = false
        level = .statusBar
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        ignoresMouseEvents = true
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        
        // Additional window configuration
        // Additional window configuration
        isMovableByWindowBackground = false
    }
    
    private func setContent(_ notification: NotificationData) {
        let view = NotificationPopupView(data: notification, isCompact: isCompact)
        let hosting = NSHostingView(rootView: view)

        // Ensure we have a contentView to attach to; if not, create one
        if contentView == nil {
            contentView = NSView(frame: frame)
        }

        // Add hosting view and pin it to the contentView's edges
        if let cv = contentView {
            hosting.translatesAutoresizingMaskIntoConstraints = false
            cv.addSubview(hosting)
            NSLayoutConstraint.activate([
                hosting.leadingAnchor.constraint(equalTo: cv.leadingAnchor),
                hosting.trailingAnchor.constraint(equalTo: cv.trailingAnchor),
                hosting.topAnchor.constraint(equalTo: cv.topAnchor),
                hosting.bottomAnchor.constraint(equalTo: cv.bottomAnchor)
            ])
        }

        hostingView = hosting
    }
    
    func updateContent(with notification: NotificationData) {
        let view = NotificationPopupView(data: notification, isCompact: isCompact)
        hostingView?.rootView = view
    }
    
    func setCompactMode(_ isCompact: Bool) {
        self.isCompact = isCompact
        // Trigger view update if we have data?
        // We don't have the data stored here, only in the view.
        // But updating the view requires the data.
        // NSHostingView.rootView retrieval?
        if let currentView = hostingView?.rootView {
            let view = NotificationPopupView(data: currentView.data, isCompact: isCompact)
            hostingView?.rootView = view
        }
    }
    
    func animateIn() {
        alphaValue = 1
        makeKeyAndOrderFront(nil)
    }
    
    func animateOut(completion: @escaping () -> Void) {
        completion()
    }
}

