//
//  SettingsViewModelTests.swift
//  KeyAutoClickerTests
//
//  Created by Henry Abrahamsen on 12/7/25.
//

import XCTest
import Combine
@testable import KeyAutoClicker

@MainActor
final class SettingsViewModelTests: XCTestCase {
    
    var sut: SettingsViewModel!
    var mockSoundService: MockSoundService!
    var mockStorageService: MockStorageService!
    var mockPermissionService: MockPermissionService!
    var mockNotificationService: MockNotificationService!
    var mockSettingsService: MockSettingsService!
    
    override func setUp() {
        super.setUp()
        
        mockSoundService = MockSoundService()
        mockStorageService = MockStorageService()
        mockPermissionService = MockPermissionService()
        mockNotificationService = MockNotificationService()
        mockSettingsService = MockSettingsService()
        let mockMacroService = MockMacroService()
        
        sut = SettingsViewModel(
            soundService: mockSoundService,
            storageService: mockStorageService,
            permissionService: mockPermissionService,
            notificationService: mockNotificationService,
            settingsService: mockSettingsService,
            macroService: mockMacroService
        )
    }
    
    override func tearDown() {
        sut = nil
        mockSoundService = nil
        mockStorageService = nil
        mockPermissionService = nil
        mockNotificationService = nil
        mockSettingsService = nil
        super.tearDown()
    }
    
    func testNotificationPlacementChangeTriggersPopup() {
        // Given
        mockNotificationService.reset()
        let newPlacement = NotificationPlacement.bottomRight
        
        // When
        sut.setNotificationPlacement(newPlacement)
        
        // Then
        XCTAssertEqual(mockNotificationService.showPopupCallCount, 1)
        XCTAssertEqual(mockNotificationService.lastShownNotification?.title, "Placement Changed")
        XCTAssertEqual(mockNotificationService.lastSetPlacement, newPlacement)
    }
    
    func testCompactModeChangeTriggersPopup() {
        // Given
        mockNotificationService.reset()
        
        // When
        sut.setCompactNotifications(true)
        
        // Then
        XCTAssertEqual(mockNotificationService.showPopupCallCount, 1)
        XCTAssertEqual(mockNotificationService.lastShownNotification?.title, "Compact Mode Enabled")
        
        // When
        mockNotificationService.reset()
        sut.setCompactNotifications(false)
        
        // Then
        XCTAssertEqual(mockNotificationService.showPopupCallCount, 1)
        XCTAssertEqual(mockNotificationService.lastShownNotification?.title, "Compact Mode Disabled")
    }
}
