//
//  NotificationManager.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/20/25.
//

import SwiftUI
import Foundation

class NotificationManager {
    static let shared = NotificationManager()

    private var activeWindows: [UUID: NSPanel] = [:]
    private var popupOrder: [UUID] = []

    var placement: NotificationPlacement = .topLeft
    let spacing: CGFloat = 0
    let popupHeight: CGFloat = 90

    private init() {}

    func showPopup(
        title: String,
        subtitle: String? = nil,
        cps: String? = nil,
        keybindString: String? = nil,
        icon: String? = nil,
        duration: TimeInterval? = 1.5, // nil = persistent
        id: UUID = UUID()
    ) {
        let popup = NotificationPopup(title: title, subtitle: subtitle, cps: cps, keybindString: keybindString, imageName: icon, height: popupHeight)
        let hosting = NSHostingController(rootView: popup)

        let window = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 300, height: popupHeight),
            styleMask: [.nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        window.isReleasedWhenClosed = false
        window.contentView = hosting.view
        window.level = .statusBar
        window.backgroundColor = .clear
        window.hasShadow = false
        window.isOpaque = false
        window.ignoresMouseEvents = true

        activeWindows[id] = window
        popupOrder.append(id)
        layoutPopups(animated: true)

        window.orderFrontRegardless()

        if let duration = duration {
            DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
                self.dismissPopup(id: id)
            }
        }
    }

    func dismissPopup(id: UUID) {
        guard let window = activeWindows[id] else { return }
        window.orderOut(nil)
        window.close()
        activeWindows.removeValue(forKey: id)
        popupOrder.removeAll { $0 == id }

        layoutPopups(animated: true)
    }

    func layoutPopups(animated: Bool) {
        guard let screen = NSScreen.main else { return }

        for (index, id) in popupOrder.enumerated() {
            guard let window = activeWindows[id] else { continue }
            let origin = placement.startingPoint(screen: screen, index: index, spacing: spacing, height: popupHeight)
            window.setFrameOrigin(origin)
        }
    }
}
