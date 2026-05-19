//
//  SettingsService.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/5/25.
//

import ServiceManagement
import Combine
import SwiftUI
import OSLog

final class SettingsService: SettingsServiceProtocol {
    
    // MARK: - Published Properties (for UI Binding)
    @Published private(set) var settings: SettingsStruct
    var settingsPublisher: Published<SettingsStruct>.Publisher { $settings }
    
    private let settingsKey = "appSettings_v1"
    private let policyEnforcer: ApplicationPolicyEnforcerProtocol
    private let userDefaults: UserDefaults

    init(
        policyEnforcer: ApplicationPolicyEnforcerProtocol = ApplicationPolicyEnforcer(),
        userDefaults: UserDefaults = .standard
    ) {
        self.policyEnforcer = policyEnforcer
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
        self.settings = newSettings
        
        // Save to UserDefaults
        do {
            let data = try JSONEncoder().encode(newSettings)
            self.userDefaults.set(data, forKey: settingsKey)
        } catch {
            Logger.settingsService.error("Failed to save settings: \(error, privacy: .public)")
        }

        if previousSettings.showInDock != newSettings.showInDock {
            configureActivationPolicy(showInDock: newSettings.showInDock)
        }

        if previousSettings.startWithSystem != newSettings.startWithSystem {
            configureLaunchAtLogin(newSettings.startWithSystem)
        }
    }
    
    func resetToDefaults() {
        updateSettings(.default)
    }

    // MARK: - Logic / Side Effects

    private func configureLaunchAtLogin(_ enable: Bool) {
        do {
            if enable {
                try SMAppService.mainApp.register()
                Logger.settingsService.info("Registered for launch at login.")
            } else {
                try SMAppService.mainApp.unregister()
                Logger.settingsService.info("Unregistered from launch at login.")
            }
        } catch {
            Logger.settingsService.error("Failed to update Launch at Login: \(error.localizedDescription, privacy: .public)")
            // On failure, revert the published value so the UI is correct
            DispatchQueue.main.async {
                self.settings.startWithSystem = !enable
            }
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
