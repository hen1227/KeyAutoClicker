//
//  AXChecking.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/8/25.
//

import ApplicationServices

/// A protocol that abstracts accessibility permission checks.
protocol AXChecking {
    /// Checks if the process is trusted for accessibility.
    func isTrusted() -> Bool
    
    /// Requests accessibility trust and shows the system prompt.
    func requestTrustWithPrompt() -> Bool
}

/// The production implementation that calls the real system APIs.
struct SystemAXChecker: AXChecking {
    func isTrusted() -> Bool {
        AXIsProcessTrusted()
    }
    
    func requestTrustWithPrompt() -> Bool {
        let options: NSDictionary = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true]
        return AXIsProcessTrustedWithOptions(options)
    }
}
