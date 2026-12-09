//
//  InputListenerProtocol.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/7/25.
//

import AppKit

@MainActor
protocol InputListenerProtocol: AnyObject {
    // MARK: - Shortcut Management
    func register(shortcut: KeyShortcut, action: @escaping () -> Void)
    func clear()
    
    // MARK: - Lifecycle Control
    func start()
    func stop()
    
    // MARK: - Event Handling
    func processEvent(_ event: NSEvent)
}
