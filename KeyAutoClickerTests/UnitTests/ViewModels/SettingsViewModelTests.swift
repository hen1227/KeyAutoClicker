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
    var mockExecutorService: MockMacroExecutorService!
    var mockSupportPurchaseService: MockSupportPurchaseService!
    var cancellables: Set<AnyCancellable>!
    
    override func setUp() {
        super.setUp()
        
        mockSoundService = MockSoundService()
        mockStorageService = MockStorageService()
        mockPermissionService = MockPermissionService()
        mockNotificationService = MockNotificationService()
        mockSettingsService = MockSettingsService()
        mockExecutorService = MockMacroExecutorService()
        mockSupportPurchaseService = MockSupportPurchaseService()
        cancellables = Set<AnyCancellable>()
        let mockMacroService = MockMacroService()
        
        sut = SettingsViewModel(
            soundService: mockSoundService,
            storageService: mockStorageService,
            permissionService: mockPermissionService,
            notificationService: mockNotificationService,
            settingsService: mockSettingsService,
            macroService: mockMacroService,
            macroExecutorService: mockExecutorService,
            supportPurchaseService: mockSupportPurchaseService
        )
    }
    
    override func tearDown() {
        sut = nil
        mockSoundService = nil
        mockStorageService = nil
        mockPermissionService = nil
        mockNotificationService = nil
        mockSettingsService = nil
        mockExecutorService = nil
        mockSupportPurchaseService = nil
        cancellables = nil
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
        XCTAssertEqual(mockNotificationService.lastShownNotification?.title, String(localized: "Placement Changed"))
        XCTAssertEqual(mockNotificationService.lastSetPlacement, newPlacement)
    }
    
    func testCompactModeChangeTriggersPopup() {
        // Given
        mockNotificationService.reset()
        
        // When
        sut.setCompactNotifications(true)
        
        // Then
        XCTAssertEqual(mockNotificationService.showPopupCallCount, 1)
        XCTAssertEqual(mockNotificationService.lastShownNotification?.title, String(localized: "Compact Mode Enabled"))
        
        // When
        mockNotificationService.reset()
        sut.setCompactNotifications(false)
        
        // Then
        XCTAssertEqual(mockNotificationService.showPopupCallCount, 1)
        XCTAssertEqual(mockNotificationService.lastShownNotification?.title, String(localized: "Compact Mode Disabled"))
    }

    func testResetAllSettings_ReappliesNotificationConfiguration() {
        // Given
        mockNotificationService.reset()
        mockSettingsService.settings.notificationPlacement = .bottomRight
        mockSettingsService.settings.useCompactNotifications = true

        // When
        sut.resetAllSettings()

        // Then
        XCTAssertEqual(mockSettingsService.resetToDefaultsCallCount, 1)
        XCTAssertEqual(mockNotificationService.setPlacementCallCount, 1)
        XCTAssertEqual(mockNotificationService.lastSetPlacement, .topRight)
        XCTAssertEqual(mockNotificationService.setCompactModeCallCount, 1)
        XCTAssertEqual(mockNotificationService.lastSetCompactMode, false)
    }

    func testSupportModalPresentationBlocksAndUnblocksExecution() {
        // When
        sut.prepareSupportModalPresentation()

        // Then
        XCTAssertTrue(mockExecutorService.isExecutionBlocked)
        XCTAssertEqual(mockExecutorService.stopAllMacrosCallCount, 1)

        // When
        sut.finishSupportModalPresentation()

        // Then
        XCTAssertFalse(mockExecutorService.isExecutionBlocked)
    }

    func testInitialization_StartsSupportPurchaseService() {
        XCTAssertEqual(mockSupportPurchaseService.startCallCount, 1)
    }

    func testSupportPurchaseState_SubscribesToSupportPurchaseService() {
        // Given
        let product = SupportProduct(
            id: SupportProductIdentifiers.developerTip,
            displayName: "Support Development",
            displayDescription: "One-time tip",
            displayPrice: "$2.99"
        )
        let expectation = XCTestExpectation(description: "Support purchase state updated")

        sut.$supportPurchaseState
            .dropFirst()
            .sink { state in
                if state.product == product {
                    expectation.fulfill()
                }
            }
            .store(in: &cancellables)

        // When
        mockSupportPurchaseService.state = SupportPurchaseState(product: product)

        // Then
        wait(for: [expectation], timeout: 1.0)
        XCTAssertEqual(sut.supportPurchaseState.product, product)
    }

    func testSupportPurchaseActions_DelegateToSupportPurchaseService() async {
        // When
        await sut.loadSupportProducts()
        await sut.purchaseSupport()
        await sut.restoreSupportPurchases()

        // Then
        XCTAssertEqual(mockSupportPurchaseService.loadProductsCallCount, 1)
        XCTAssertEqual(mockSupportPurchaseService.purchaseSupportCallCount, 1)
        XCTAssertEqual(mockSupportPurchaseService.restorePurchasesCallCount, 1)
    }
}
