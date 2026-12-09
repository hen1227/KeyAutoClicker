//
//  InputListener.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/18/25.
//

import AppKit

@MainActor
final class InputListener: InputListenerProtocol {
    var monitor: Any?
    var localMonitor: Any?
    var shortcuts: [(KeyShortcut, () -> Void)] = []


    func register(shortcut: KeyShortcut, action: @escaping () -> Void) {
        shortcuts.append((shortcut, action))
    }

    func clear() {
        shortcuts.removeAll()
    }

    func start() {
        stop()
        monitor = NSEvent.addGlobalMonitorForEvents(matching: [.keyDown, .keyUp], handler: globalSearchAndDispatch)
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp], handler: localSearchAndDispatch)
    }

    func stop() {
        if let monitor = monitor {
            NSEvent.removeMonitor(monitor)
            self.monitor = nil
        }
        if let localMonitor = localMonitor {
            NSEvent.removeMonitor(localMonitor)
            self.localMonitor = nil
        }
    }

    func localSearchAndDispatch(event: NSEvent) -> NSEvent {
        processEvent(event)
        return event
    }

    func globalSearchAndDispatch(event: NSEvent) {
        processEvent(event)
    }

    func processEvent(_ event: NSEvent) {
        // Don't record here - recording has its own monitor
        if event.type == .keyDown {
            for (shortcut, action) in shortcuts {
                if shortcut.matches(event: event) {
                    action()
                }
            }
        }
    }
}
