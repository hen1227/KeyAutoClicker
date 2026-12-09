// 
//  PermissionService.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/1/25.
//

import AppKit
import Combine
import ApplicationServices
import OSLog

@MainActor
final class PermissionService: ObservableObject, PermissionServiceProtocol {
    
    // MARK: - Published Properties
    
    @Published private(set) var hasAccessibilityPermission: Bool = false
    @Published private(set) var permissionError: PermissionError?
    @Published private(set) var lastPermissionCheck: Date?
    
    // MARK: - Public Properties
    
    var hasAccessibilityPermissionPublisher: AnyPublisher<Bool, Never> {
        $hasAccessibilityPermission.eraseToAnyPublisher()
    }
    
    var permissionErrorPublisher: AnyPublisher<PermissionError?, Never> {
        $permissionError.eraseToAnyPublisher()
    }
    
    var isProcessTrusted: Bool {
        axChecker.isTrusted()
    }
    
    // MARK: - Services
    
    private let notificationService: NotificationServiceProtocol
    
    private let axChecker: AXChecking
    private let userDefaults: KeyValueStore
    private let timerScheduler: TimerScheduling
    private let workspace: WorkspaceOperations
    private let dateProvider: DateProvider
    
    // MARK: - Private Properties
    
    private var permissionCheckTimer: TimerCancellable?
    private var isMonitoring = false
    private let temporaryCheckInterval: TimeInterval = 2.0 // Only used when explicitly waiting for permission
    
    // UserDefaults keys
    private let hasShownPermissionPromptKey = "hasShownAccessibilityPermissionPrompt"
    private let lastPermissionStatusKey = "lastAccessibilityPermissionStatus"
    
    // MARK: - Initialization
    
    init(
        notificationService: NotificationServiceProtocol,
        axChecker: AXChecking = SystemAXChecker(),
        userDefaults: KeyValueStore = UserDefaults.standard,
        timerScheduler: TimerScheduling = SystemTimerScheduler(),
        workspace: WorkspaceOperations = NSWorkspace.shared,
        dateProvider: DateProvider = SystemDateProvider(),
    ) {
        
        self.notificationService = notificationService
        self.axChecker = axChecker
        self.userDefaults = userDefaults
        self.timerScheduler = timerScheduler
        self.workspace = workspace
        self.dateProvider = dateProvider
        
        Task {
            await checkAndUpdatePermissionStatus()
        }
    }
    
    deinit {
        isMonitoring = false
        
        permissionCheckTimer?.invalidate()
        permissionCheckTimer = nil
    }
    
    // MARK: - Public Methods
    
    func hasAccessibilityPermission() async -> Bool {
        // Callers should explicitly call refreshPermissionStatus() if they need fresh data
        return hasAccessibilityPermission
    }
    
    @discardableResult
    func requestAccessibilityPermission(showPrompt: Bool = true) async -> Bool {
        // First, do a fresh check
        await checkAndUpdatePermissionStatus()
        
        // If already trusted, we're done
        if hasAccessibilityPermission {
            return true
        }
        
        // If not trusted and should show prompt
        if showPrompt {
            let hasAskedBefore = userDefaults.bool(forKey: hasShownPermissionPromptKey)
            
            // Ask every time. The request is idempotent and macOS shows its native
            // prompt at most once per app, but the call itself is what registers
            // KeyAutoClicker with TCC and so puts it in the Accessibility list. Gating
            // it behind `hasAskedBefore` meant a single failed first attempt left the
            // app permanently absent from that list, forcing users to add it by hand.
            let trusted = axChecker.requestTrustWithPrompt()
            
            userDefaults.set(true, forKey: hasShownPermissionPromptKey)
            
            if trusted {
                hasAccessibilityPermission = true
                savePermissionStatus(true)
                return true
            }
            
            // The system prompt only appears on the first request. After that, take the
            // user straight to the Accessibility pane - where the app is now listed.
            if hasAskedBefore {
                openAccessibilityPreferences()
            }
            
            startTemporaryMonitoring()
        }
        
        hasAccessibilityPermission = false
        permissionError = .accessibilityDenied
        savePermissionStatus(false)
        
        return false
    }
    
    @discardableResult
    func requestAccessibilityPermission() async -> Bool {
        await requestAccessibilityPermission(showPrompt: true)
    }
    
    private func startTemporaryMonitoring() {
        guard !isMonitoring else { return }
        
        isMonitoring = true
        
        // Monitor for a limited time (e.g., 30 seconds) then stop
        var checkCount = 0
        let maxChecks = 15 // 15 checks * 2 seconds = 30 seconds
        
        permissionCheckTimer = timerScheduler.schedule(interval: temporaryCheckInterval, repeats: true) { [weak self] in
            Task { @MainActor [weak self] in
                guard let self = self else {
                    // We're in a closure, so we can't `self.permissionCheckTimer?.cancel()`
                    // But the timer itself is managed by the scheduler, which will stop
                    // when its cancellable is de-referenced.
                    return
                }
                
                checkCount += 1
                
                await self.checkAndUpdatePermissionStatus()
                
                // Stop if permission granted or max checks reached
                if self.hasAccessibilityPermission || checkCount >= maxChecks {
                    self.stopMonitoring()
                    
                    if checkCount >= maxChecks && !self.hasAccessibilityPermission {
                        // Timed out waiting for permission
                        Logger.permissionService.debug("Stopped checking for permission after timeout")
                    }
                }
            }
        }
    }
    
    func stopMonitoring() {
        isMonitoring = false
        
        permissionCheckTimer?.invalidate()
        permissionCheckTimer = nil
    }
    
    func openAccessibilityPreferences() {
        if #available(macOS 13.0, *) {
            // For Ventura and later
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                _ = workspace.open(url)
            } else {
                permissionError = .systemPreferencesUnavailable
            }
        } else {
            // For older macOS versions
            let prefPaneURL = "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
            if let url = URL(string: prefPaneURL) {
                _ = workspace.open(url)
            } else {
                // Fallback to opening System Preferences
                _ = workspace.open(URL(fileURLWithPath: "/System/Library/PreferencePanes/Security.prefPane"))
            }
        }
    }
    
    func canMonitorInput() -> Bool {
        // Return cached value - don't check automatically
        return hasAccessibilityPermission
    }
    
    func canSimulateInput() -> Bool {
        // Return cached value - don't check automatically
        return hasAccessibilityPermission
    }
    
    func refreshPermissionStatus() async {
        await checkAndUpdatePermissionStatus()
    }
    
    // MARK: - Private Methods
    
    private func markPromptShownIfNeeded() {
        if userDefaults.bool(forKey: hasShownPermissionPromptKey) == false {
            userDefaults.set(true, forKey: hasShownPermissionPromptKey)
        }
    }
    
    @MainActor
    private func checkAndUpdatePermissionStatus() async {
        let trusted = axChecker.isTrusted()
        let previousStatus = hasAccessibilityPermission
        
        hasAccessibilityPermission = trusted
        lastPermissionCheck = dateProvider.now()
        
        // Clear error if permission is granted
        if trusted {
            permissionError = nil
        } else if permissionError == nil {
            permissionError = .accessibilityDenied
        }
        
        // Save status to UserDefaults
        savePermissionStatus(trusted)
        
        // If status changed, notify
        if previousStatus != trusted {
            handlePermissionStatusChange(from: previousStatus, to: trusted)
        }
    }
    
    private func savePermissionStatus(_ status: Bool) {
        userDefaults.set(status, forKey: lastPermissionStatusKey)
    }
    
    private func handlePermissionStatusChange(from oldStatus: Bool, to newStatus: Bool) {
        if newStatus {
            // Permission granted
            Logger.permissionService.info("✅ Accessibility permission granted")
            showPermissionGrantedNotification()
            
            // CHANGED: Always stop monitoring when permission is granted
            stopMonitoring()
        } else {
            // Permission revoked
            Logger.permissionService.warning("⚠️ Accessibility permission revoked")
            showPermissionRevokedNotification()
            
            // CHANGED: Don't automatically start monitoring
            // User must explicitly request permission again
        }
    }
    
    private func showPermissionGrantedNotification() {
        notificationService.showPopup(
            title: String(localized: "Permission Granted", comment: "Notification title after accessibility permission is granted."),
            subtitle: String(localized: "KeyAutoClicker can now monitor and simulate input", comment: "Notification subtitle after accessibility permission is granted."),
            metadata: NotificationMetadata(
                icon: "checkmark.circle.fill"
            ),
            style: .success,
            duration: 2.0,
            id: UUID()
        )
    }
    
    private func showPermissionRevokedNotification() {
        notificationService.showPopup(
            title: String(localized: "Permission Revoked", comment: "Notification title after accessibility permission is revoked."),
            subtitle: String(localized: "KeyAutoClicker requires system permission to function", comment: "Notification subtitle after accessibility permission is revoked."),
            metadata: NotificationMetadata(
                icon: "exclamationmark.triangle.fill"
            ),
            style: .error,
            duration: 5.0,
            id: UUID()
        )
    }
}

// MARK: - Convenience Extensions

extension PermissionService {
    /// Quick check if all required permissions are granted (cached value)
    var hasAllRequiredPermissions: Bool {
        hasAccessibilityPermission
    }
    
    /// Check if this is the first time requesting permissions
    var isFirstPermissionRequest: Bool {
        !userDefaults.bool(forKey: hasShownPermissionPromptKey)
    }
    
    /// Reset the "has shown prompt" flag (useful for testing or after app reinstall)
    func resetPermissionPromptFlag() {
        userDefaults.removeObject(forKey: hasShownPermissionPromptKey)
    }
    
    /// Get a user-friendly description of the current permission status
    var permissionStatusDescription: String {
        if hasAccessibilityPermission {
            return String(localized: "All permissions granted", comment: "Permission status description when permissions are granted.")
        } else {
            return String(localized: "System permission required", comment: "Permission status description when system permission is missing.")
        }
    }
    
    /// Get time since last permission check
    var timeSinceLastCheck: TimeInterval? {
        guard let lastCheck = lastPermissionCheck else { return nil }
        return dateProvider.now().timeIntervalSince(lastCheck)
    }
    
    /// Check if permission status might be stale (e.g., > 5 minutes old)
    var shouldRefreshPermissionStatus: Bool {
        guard let timeSince = timeSinceLastCheck else { return true }
        return timeSince > 1800 // 60 minutes
    }
}

extension Logger {
    static let permissionService = Logger(subsystem: Bundle.main.bundleIdentifier ?? "KeyAutoClicker", category: "PermissionService")
}
