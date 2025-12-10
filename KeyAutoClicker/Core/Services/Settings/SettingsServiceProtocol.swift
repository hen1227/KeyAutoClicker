//
//  SettingsServiceProtocol.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/5/25.
//

import Foundation
import SwiftUI
import Combine
import ServiceManagement

protocol SettingsServiceProtocol {
    var settingsPublisher: Published<SettingsStruct>.Publisher { get }
    var settings: SettingsStruct { get }
    
    func updateSettings(_ newSettings: SettingsStruct)
    func resetToDefaults()
    
    func set(startWithSystem: Bool)
    func set(showInMenuBar: Bool)
    func set(showInDock: Bool)
    func set(keepRunningOnClose: Bool)
    func set(soundVolume: Double)
    func set(useCompactNotifications: Bool)
    func set(playSounds: Bool)
    func set(globalStopKey: String)
    func updateGlobalShortcut(_ shortcut: KeyShortcut)
    func set(notificationPlacement: NotificationPlacement)
}
