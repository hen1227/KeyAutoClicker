//
//  MockApplicationPolicyEnforcer.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 12/7/25.
//

@testable import KeyAutoClicker
import AppKit

class MockApplicationPolicyEnforcer: ApplicationPolicyEnforcerProtocol {
    var lastPolicy: NSApplication.ActivationPolicy?
    var activateCalledCount = 0
    var activateIgnoringOtherApps = false
    
    func setActivationPolicy(_ policy: NSApplication.ActivationPolicy) {
        lastPolicy = policy
    }
    
    func activate(ignoringOtherApps: Bool) {
        activateCalledCount += 1
        activateIgnoringOtherApps = ignoringOtherApps
    }
}
