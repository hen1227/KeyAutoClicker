//
//  PermissionServiceProtocol.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/1/25.
//

import Combine
import Foundation

@MainActor
protocol PermissionServiceProtocol: AnyObject {
    // MARK: - Observable State
    
    /// Publisher for accessibility permission status changes
    /// Note: Changes only occur when explicitly checked or requested
    var hasAccessibilityPermissionPublisher: AnyPublisher<Bool, Never> { get }
    
    /// Publisher for any permission-related errors
    var permissionErrorPublisher: AnyPublisher<PermissionError?, Never> { get }
    
    // MARK: - Current State
    
    /// Current cached accessibility permission status
    /// Note: This returns cached value - use refreshPermissionStatus() for fresh check
    var hasAccessibilityPermission: Bool { get }
    
    /// Whether the app is currently trusted for accessibility
    /// Note: This performs a real-time check, not cached
    var isProcessTrusted: Bool { get }
    
    /// The last time permissions were checked
    var lastPermissionCheck: Date? { get }
    
    /// Whether the cached permission status might be stale
    var shouldRefreshPermissionStatus: Bool { get }
    
    /// Time interval since last permission check
    var timeSinceLastCheck: TimeInterval? { get }
    
    /// Whether the app has never asked the system for accessibility access.
    /// Used on first launch to register with TCC so the app shows up in
    /// Privacy & Security > Accessibility before the user goes looking for it.
    var isFirstPermissionRequest: Bool { get }
    
    // MARK: - Core Methods
    
    /// Get cached accessibility permission status
    /// - Returns: Cached permission status (use refreshPermissionStatus for fresh check)
    func hasAccessibilityPermission() async -> Bool
    
    /// Request accessibility permissions from the user
    /// Will perform a fresh check before requesting
    /// - Parameter showPrompt: Whether to show the system prompt
    /// - Returns: True if permissions were granted
    @discardableResult
    func requestAccessibilityPermission(showPrompt: Bool) async -> Bool
    
    /// Convenience method that shows prompt by default
    @discardableResult
    func requestAccessibilityPermission() async -> Bool
    
    /// Stop monitoring for permission changes
    func stopMonitoring()
    
    /// Open System Preferences to the Privacy & Security > Accessibility pane
    func openAccessibilityPreferences()
    
    /// Check if the app can monitor input events (returns cached value)
    func canMonitorInput() -> Bool
    
    /// Check if the app can simulate input events (returns cached value)
    func canSimulateInput() -> Bool
    
    /// Manually refresh permission status with a fresh check
    /// This is the primary way to update permission status in manual mode
    func refreshPermissionStatus() async
}

// MARK: - Permission Error Types

enum PermissionError: LocalizedError, Equatable {
    
    static func == (lhs: PermissionError, rhs: PermissionError) -> Bool {
        switch (lhs, rhs) {
        case (.accessibilityDenied, .accessibilityDenied),
             (.accessibilityNotDetermined, .accessibilityNotDetermined),
             (.systemPreferencesUnavailable, .systemPreferencesUnavailable):
            return true
        case let (.permissionCheckFailed(l), .permissionCheckFailed(r)):
            let le = l as NSError
            let re = r as NSError
            return le.domain == re.domain && le.code == re.code
        default:
            return false
        }
    }
    
    case accessibilityDenied
    case accessibilityNotDetermined
    case systemPreferencesUnavailable
    case permissionCheckFailed(underlying: Error)
    
    var errorDescription: String? {
        switch self {
        case .accessibilityDenied:
            return String(localized: "System permission denied. Please grant permission in System Settings.", comment: "Permission error description.")
        case .accessibilityNotDetermined:
            return String(localized: "System permission status could not be determined.", comment: "Permission error description.")
        case .systemPreferencesUnavailable:
            return String(localized: "Unable to open System Settings.", comment: "Permission error description.")
        case .permissionCheckFailed(let error):
            return String(localized: "Failed to check permissions: \(error.localizedDescription)", comment: "Permission error description with underlying error.")
        }
    }
    
    var recoverySuggestion: String? {
        switch self {
        case .accessibilityDenied, .accessibilityNotDetermined:
            return String(localized: "Open System Settings > Privacy & Security and grant permission to KeyAutoClicker.", comment: "Permission error recovery suggestion.")
        case .systemPreferencesUnavailable:
            return String(localized: "Manually open System Settings and navigate to Privacy & Security.", comment: "Permission error recovery suggestion.")
        case .permissionCheckFailed:
            return String(localized: "Try restarting the application or contact support if the issue persists.", comment: "Permission error recovery suggestion.")
        }
    }
}
