//
//  ApplicationPolicyEnforcer.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 12/7/25.
//


import AppKit

protocol ApplicationPolicyEnforcerProtocol {
    func setActivationPolicy(_ policy: NSApplication.ActivationPolicy)
    func activate(ignoringOtherApps: Bool)
}

class ApplicationPolicyEnforcer: ApplicationPolicyEnforcerProtocol {
    func setActivationPolicy(_ policy: NSApplication.ActivationPolicy) {
        NSApp.setActivationPolicy(policy)
    }
    
    func activate(ignoringOtherApps: Bool) {
        NSApp.activate(ignoringOtherApps: ignoringOtherApps)
    }
}
