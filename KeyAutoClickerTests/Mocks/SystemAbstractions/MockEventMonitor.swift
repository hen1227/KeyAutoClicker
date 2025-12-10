//
//  MockEventMonitor.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/28/25.
//


import Foundation
import AppKit
@testable import KeyAutoClicker

/// A mock for simulating key presses
class MockEventMonitor: EventMonitorProtocol {
    var isMonitoring = false
    var handler: ((NSEvent) -> NSEvent?)?
    
    func start(handler: @escaping (NSEvent) -> NSEvent?) {
        isMonitoring = true
        self.handler = handler
    }
    
    func stop() {
        isMonitoring = false
        handler = nil
    }
    
    func simulateEvent(_ event: NSEvent) {
        _ = handler?(event)
    }
}
