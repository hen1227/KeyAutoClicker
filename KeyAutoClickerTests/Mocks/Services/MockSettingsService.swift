//
//  MockSettingsService.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/7/25.
//

@testable import KeyAutoClicker
import Foundation
import Combine
import XCTest
import SwiftUI // Needed for @Published

@MainActor
final class MockSettingsService: SettingsServiceProtocol {
    
    // MARK: - Protocol State
    
    @Published var settings: SettingsStruct = .default
    var settingsPublisher: Published<SettingsStruct>.Publisher { $settings }
    
    // MARK: - Testable Properties
    
    var updateSettingsCallCount = 0
    var resetToDefaultsCallCount = 0
    var setStartWithSystemCallCount = 0
    var setShowInMenuBarCallCount = 0
    var setSoundVolumeCallCount = 0
    var setUseCompactNotificationsCallCount = 0
    var setPlaySoundsCallCount = 0
    var setShowInDockCallCount = 0
    var setKeepRunningOnCloseCallCount = 0
    var setGlobalStopKeyCallCount = 0
    var setGlobalStopShortcutCallCount = 0
    var setNotificationPlacementCallCount = 0

    // MARK: - Protocol Methods
    
    func updateSettings(_ newSettings: SettingsStruct) {
        updateSettingsCallCount += 1
        self.settings = newSettings
    }
    
    func resetToDefaults() {
        resetToDefaultsCallCount += 1
        self.settings = .default
    }
    
    func set(startWithSystem: Bool) {
        setStartWithSystemCallCount += 1
        self.settings.startWithSystem = startWithSystem
    }
    
    func set(showInMenuBar: Bool) {
        setShowInMenuBarCallCount += 1
        self.settings.showInMenuBar = showInMenuBar
    }
    
    func set(showInDock: Bool) {
        setShowInDockCallCount += 1
        self.settings.showInDock = showInDock
    }
    
    func set(keepRunningOnClose: Bool) {
        setKeepRunningOnCloseCallCount += 1
        self.settings.keepRunningOnClose = keepRunningOnClose
    }
    
    func set(soundVolume: Double) {
        setSoundVolumeCallCount += 1
        self.settings.soundVolume = soundVolume
    }
    
    func set(useCompactNotifications: Bool) {
        setUseCompactNotificationsCallCount += 1
        self.settings.useCompactNotifications = useCompactNotifications
    }
    
    func set(playSounds: Bool) {
        setPlaySoundsCallCount += 1
        self.settings.playSounds = playSounds
    }
    
    func set(globalStopKey: String) {
        setGlobalStopKeyCallCount += 1
        self.settings.globalStopKey = globalStopKey
    }
    
    func updateGlobalShortcut(_ shortcut: KeyShortcut) {
        setGlobalStopShortcutCallCount += 1
        self.settings.globalStopShortcut = shortcut
    }
    
    func set(notificationPlacement: NotificationPlacement) {
        setNotificationPlacementCallCount += 1
        self.settings.notificationPlacement = notificationPlacement
    }
    
    // MARK: - Test Helper
    
    /// Call this in your test's `setUp()`
    func reset() {
        settings = .default
        
        updateSettingsCallCount = 0
        resetToDefaultsCallCount = 0
        setStartWithSystemCallCount = 0
        setShowInMenuBarCallCount = 0
        setSoundVolumeCallCount = 0
        setSoundVolumeCallCount = 0
        setUseCompactNotificationsCallCount = 0
        setPlaySoundsCallCount = 0
        setPlaySoundsCallCount = 0
        setShowInDockCallCount = 0
        setKeepRunningOnCloseCallCount = 0
        setGlobalStopKeyCallCount = 0
        setGlobalStopShortcutCallCount = 0
        setNotificationPlacementCallCount = 0
    }
}
