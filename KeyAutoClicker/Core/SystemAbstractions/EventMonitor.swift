//
//  EventMonitor.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/18/25.
//

import AppKit

protocol EventMonitorProtocol {
    func start(handler: @escaping (NSEvent) -> NSEvent?)
    func stop()
}


/// Production implementation: runs an actual local monitor
class SystemEventMonitor: EventMonitorProtocol {
    private var monitor: Any?
    private let mask: NSEvent.EventTypeMask
    
    init(mask: NSEvent.EventTypeMask) {
        self.mask = mask
    }
    
    func start(handler: @escaping (NSEvent) -> NSEvent?) {
        stop()
        monitor = NSEvent.addLocalMonitorForEvents(matching: mask, handler: handler)
    }
    
    func stop() {
        if let monitor = monitor {
            NSEvent.removeMonitor(monitor)
            self.monitor = nil
        }
    }
    
    deinit {
        stop()
    }
}
