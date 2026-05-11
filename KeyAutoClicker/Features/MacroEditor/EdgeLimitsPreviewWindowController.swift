//
//  EdgeLimitsPreviewWindowController.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/3/26.
//

import AppKit
import SwiftUI

@MainActor
protocol EdgeLimitsPreviewing: AnyObject {
    func show(limits: EdgeLimits)
    func hide()
}

/// No-op implementation used as the default in tests / non-UI contexts so
/// `MacroEditorViewModel` can be constructed without spawning real windows.
@MainActor
final class NoOpEdgeLimitsPreview: EdgeLimitsPreviewing {
    func show(limits: EdgeLimits) {}
    func hide() {}
}

/// Production implementation. When asked to show, opens one borderless,
/// transparent, click-through window per connected screen and renders an
/// `EdgeLimitsPreviewOverlay` in each. Auto-hides after a short timer and
/// cross-fades when changes arrive in quick succession (e.g. while dragging
/// a threshold slider).
@MainActor
final class EdgeLimitsPreviewWindowController: EdgeLimitsPreviewing {

    private struct Entry {
        let window: NSWindow
        let host: NSHostingController<EdgeLimitsPreviewOverlay>
    }

    private var entries: [Entry] = []
    private var hideTask: Task<Void, Never>?

    private let visibleDuration: TimeInterval = 1.4
    private let fadeInDuration: TimeInterval = 0.12
    private let fadeOutDuration: TimeInterval = 0.35

    deinit {
        hideTask?.cancel()
        // Order out any remaining windows on the main thread. Capture by value
        // so the closure doesn't reference `self` (which is being deallocated).
        let windowsToClose = entries.map(\.window)
        if !windowsToClose.isEmpty {
            DispatchQueue.main.async {
                for window in windowsToClose { window.orderOut(nil) }
            }
        }
    }

    func show(limits: EdgeLimits) {
        guard limits.isEnabled else {
            hide()
            return
        }

        let screens = NSScreen.screens
        guard !screens.isEmpty else { return }

        rebuild(forScreens: screens, limits: limits)
        scheduleAutoHide()
    }

    func hide() {
        hideTask?.cancel()
        hideTask = nil
        guard !entries.isEmpty else { return }

        let entriesToFade = entries
        entries = []

        NSAnimationContext.runAnimationGroup({ context in
            context.duration = fadeOutDuration
            context.allowsImplicitAnimation = true
            for entry in entriesToFade {
                entry.window.animator().alphaValue = 0
            }
        }, completionHandler: {
            for entry in entriesToFade {
                entry.window.orderOut(nil)
            }
        })
    }

    private func rebuild(forScreens screens: [NSScreen], limits: EdgeLimits) {
        // Reuse existing windows when the screen layout is unchanged so the
        // user sees a smooth update rather than a flash on every keystroke.
        if entries.count == screens.count,
           zip(entries, screens).allSatisfy({ $0.window.frame == $1.frame }) {
            for (entry, _) in zip(entries, screens) {
                entry.host.rootView = EdgeLimitsPreviewOverlay(limits: limits)
                entry.window.alphaValue = 1
                entry.window.orderFrontRegardless()
            }
            return
        }

        // Layout changed: tear down and recreate.
        for entry in entries { entry.window.orderOut(nil) }
        entries.removeAll()

        for screen in screens {
            let overlay = EdgeLimitsPreviewOverlay(limits: limits)
            let host = NSHostingController(rootView: overlay)
            host.view.frame = NSRect(origin: .zero, size: screen.frame.size)

            let window = NSWindow(
                contentRect: screen.frame,
                styleMask: .borderless,
                backing: .buffered,
                defer: false,
                screen: screen
            )
            window.contentViewController = host
            window.level = .statusBar
            window.backgroundColor = .clear
            window.isOpaque = false
            window.hasShadow = false
            window.ignoresMouseEvents = true
            window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
            window.alphaValue = 0

            window.orderFrontRegardless()
            entries.append(Entry(window: window, host: host))

            NSAnimationContext.runAnimationGroup { context in
                context.duration = fadeInDuration
                window.animator().alphaValue = 1
            }
        }
    }

    private func scheduleAutoHide() {
        hideTask?.cancel()
        hideTask = Task { [weak self, visibleDuration] in
            try? await Task.sleep(nanoseconds: UInt64(visibleDuration * 1_000_000_000))
            guard !Task.isCancelled else { return }
            self?.hide()
        }
    }
}
