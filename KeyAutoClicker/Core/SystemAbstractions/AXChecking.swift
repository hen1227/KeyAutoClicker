//
//  AXChecking.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/8/25.
//

import ApplicationServices
import CoreGraphics

/// A protocol that abstracts accessibility permission checks.
protocol AXChecking {
    /// Checks if the process is trusted for accessibility.
    func isTrusted() -> Bool
    
    /// Asks the system for accessibility (post-event) access.
    ///
    /// Calling this is also what registers the app with TCC, so it is the only
    /// reason KeyAutoClicker shows up in Privacy & Security → Accessibility.
    func requestTrustWithPrompt() -> Bool
}

/// The production implementation that calls the real system APIs.
struct SystemAXChecker: AXChecking {
    func isTrusted() -> Bool {
        // Deliberately not CGPreflightPostEventAccess(): that result is cached for the
        // lifetime of the process, so it keeps reporting `true` after the user revokes
        // the grant in System Settings. AXIsProcessTrusted() reads the live status and
        // is what the permission polling in PermissionService depends on.
        AXIsProcessTrusted()
    }
    
    func requestTrustWithPrompt() -> Bool {
        // App Sandbox suppresses the AXIsProcessTrustedWithOptions prompt entirely and
        // never registers the app with TCC, so a sandboxed build is missing from the
        // Accessibility list and users have to add it by hand with the "+" button.
        // CGRequestPostEventAccess() is the sandbox-safe equivalent: it asks for exactly
        // the permission CGEvent.post needs, shows the system prompt the first time, and
        // registers the app so it appears (unchecked) in the Accessibility list.
        if CGPreflightPostEventAccess() {
            return true
        }
        
        return CGRequestPostEventAccess()
    }
}
