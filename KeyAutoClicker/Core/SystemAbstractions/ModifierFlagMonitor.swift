//
//  ModifierFlagMonitorProtocol.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/11/25.
//


import AppKit

@MainActor
protocol ModifierFlagMonitorProtocol {
    /// The most recent system-wide modifier flags.
    var currentFlags: CGEventFlags { get }
}


@MainActor
class SystemModifierFlagMonitor: ModifierFlagMonitorProtocol {
    
    /// The shared, singleton instance.
    static let shared = SystemModifierFlagMonitor()
    
    @Published private(set) var currentFlags: CGEventFlags = []
    private var monitor: Any?

    @MainActor
    private init() {
        startMonitoring()
    }

    @MainActor
    deinit {
        stopMonitoring()
    }

    @MainActor
    private func startMonitoring() {
        // Ensure we don't create multiple monitors
        guard monitor == nil else { return }
        
        // Add a global monitor for when Shift, Cmd, Opt, etc. change
        monitor = NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            
            // The monitor handler can run on a background thread.
            // We must dispatch back to the MainActor to update our @Published state.
            let newFlags = event.modifierFlags.toCGEventFlags()
            Task { @MainActor in
                self?.currentFlags = newFlags
            }
        }
    }

    @MainActor
    private func stopMonitoring() {
        if let monitor = monitor {
            NSEvent.removeMonitor(monitor)
            self.monitor = nil
        }
    }
}

// Helper extension to easily convert from NSEvent to CGEvent flags
extension NSEvent.ModifierFlags {
    func toCGEventFlags() -> CGEventFlags {
        var flags: CGEventFlags = []
        if contains(.command) { flags.insert(.maskCommand) }
        if contains(.option) { flags.insert(.maskAlternate) }
        if contains(.control) { flags.insert(.maskControl) }
        if contains(.shift) { flags.insert(.maskShift) }
        if contains(.capsLock) { flags.insert(.maskAlphaShift) }
        return flags
    }
}

