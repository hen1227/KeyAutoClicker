//
//  SettingsService.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/5/25.
//

import Combine
import SwiftUI
import OSLog

final class SettingsService: SettingsServiceProtocol {
    
    // MARK: - Published Properties (for UI Binding)
    @Published private(set) var settings: SettingsStruct
    var settingsPublisher: Published<SettingsStruct>.Publisher { $settings }
    
    private let settingsKey = "appSettings_v1"
    private let policyEnforcer: ApplicationPolicyEnforcerProtocol
    private let launchAtLoginManager: LaunchAtLoginManaging
    private let userDefaults: UserDefaults

    init(
        policyEnforcer: ApplicationPolicyEnforcerProtocol = ApplicationPolicyEnforcer(),
        launchAtLoginManager: LaunchAtLoginManaging = SystemLaunchAtLoginManager(),
        userDefaults: UserDefaults = .standard
    ) {
        self.policyEnforcer = policyEnforcer
        self.launchAtLoginManager = launchAtLoginManager
        self.userDefaults = userDefaults
        // Load from UserDefaults or set to default
        if let data = userDefaults.data(forKey: settingsKey),
           let decoded = try? JSONDecoder().decode(SettingsStruct.self, from: data) {
            self.settings = decoded
        } else {
            self.settings = .default
        }
        
        // Initial sync of activation policy
        configureActivationPolicy(showInDock: self.settings.showInDock)
    }
    
    // A single method to update and save settings
    func updateSettings(_ newSettings: SettingsStruct) {
        let previousSettings = self.settings
        var appliedSettings = newSettings

        if previousSettings.startWithSystem != newSettings.startWithSystem,
           !configureLaunchAtLogin(newSettings.startWithSystem) {
            appliedSettings.startWithSystem = previousSettings.startWithSystem
        }

        self.settings = appliedSettings
        
        // Save to UserDefaults
        do {
            let data = try JSONEncoder().encode(appliedSettings)
            self.userDefaults.set(data, forKey: settingsKey)
        } catch {
            Logger.settingsService.error("Failed to save settings: \(error, privacy: .public)")
        }

        if previousSettings.showInDock != appliedSettings.showInDock {
            configureActivationPolicy(showInDock: appliedSettings.showInDock)
        }
    }
    
    func resetToDefaults() {
        updateSettings(.default)
    }

    // MARK: - Logic / Side Effects

    @discardableResult
    private func configureLaunchAtLogin(_ enable: Bool) -> Bool {
        do {
            try launchAtLoginManager.setEnabled(enable)
            Logger.settingsService.info("Launch at login set to \(enable, privacy: .public).")
            return true
        } catch {
            Logger.settingsService.error("Failed to update Launch at Login: \(error.localizedDescription, privacy: .public)")
            return false
        }
    }
    
    private func configureActivationPolicy(showInDock: Bool) {
        // Must run on main thread
        DispatchQueue.main.async {
            self.policyEnforcer.setActivationPolicy(showInDock ? .regular : .accessory)
            if showInDock {
                self.policyEnforcer.activate(ignoringOtherApps: true)
            }
        }
    }

    // MARK: - Protocol Setters
    func set(startWithSystem: Bool) {
        var newSettings = self.settings
        newSettings.startWithSystem = startWithSystem
        updateSettings(newSettings)
    }
    
    
    func set(showInMenuBar: Bool) {
        if !showInMenuBar && !settings.showInDock {
            return
        }
        
        var newSettings = self.settings
        newSettings.showInMenuBar = showInMenuBar
        
        
        if !showInMenuBar {
            newSettings.keepRunningOnClose = false
        }
        
        updateSettings(newSettings)
    }
    
    func set(soundVolume: Double) {
        var newSettings = self.settings
        newSettings.soundVolume = soundVolume
        updateSettings(newSettings)
    }
    
    func set(useCompactNotifications: Bool) {
        var newSettings = self.settings
        newSettings.useCompactNotifications = useCompactNotifications
        updateSettings(newSettings)
    }
    
    func set(playSounds: Bool) {
        var newSettings = self.settings
        newSettings.playSounds = playSounds
        updateSettings(newSettings)
    }
    
    func set(showInDock: Bool) {
        // Validation: Prevent disabling Dock if Menu Bar is also disabled
        if !showInDock && !settings.showInMenuBar {
            return
        }
        
        var newSettings = self.settings
        newSettings.showInDock = showInDock
        updateSettings(newSettings)
    }
    
    func set(keepRunningOnClose: Bool) {
        var newSettings = self.settings

        // In order to keep running on close, we need to show in menu bar
        if keepRunningOnClose && !settings.showInMenuBar {
            newSettings.showInMenuBar = true
        }
        
        newSettings.keepRunningOnClose = keepRunningOnClose
        updateSettings(newSettings)
    }
    
    func set(globalStopKey: String) {
        var newSettings = self.settings
        newSettings.globalStopKey = globalStopKey
        updateSettings(newSettings)
    }
    
    func updateGlobalShortcut(_ shortcut: KeyShortcut) {
        var newSettings = self.settings
        newSettings.setGlobalStopShortcut(shortcut)
        updateSettings(newSettings)
    }
    
    func set(notificationPlacement: NotificationPlacement) {
        var newSettings = self.settings
        newSettings.notificationPlacement = notificationPlacement
        updateSettings(newSettings)
    }
}

extension Logger {
    static let settingsService = Logger(subsystem: Bundle.main.bundleIdentifier ?? "KeyAutoClicker", category: "SettingsService")
}
