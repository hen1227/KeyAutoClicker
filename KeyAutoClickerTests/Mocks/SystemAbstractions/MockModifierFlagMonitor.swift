//
//  MockModifierFlagMonitor.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/11/25.
//

@testable import KeyAutoClicker
import CoreGraphics

@MainActor
class MockModifierFlagMonitor: ModifierFlagMonitorProtocol {
    var currentFlags: CGEventFlags = []
    
    func reset() {
        currentFlags = []
    }
}
