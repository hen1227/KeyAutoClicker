//
//  SettingsVisibilityTests.swift
//  KeyAutoClickerTests
//
//  Created by Henry Abrahamsen on 12/7/25.
//

import XCTest
@testable import KeyAutoClicker

@MainActor
final class SettingsVisibilityTests: XCTestCase {
    
    var service: SettingsService!
    var mockEnforcer: MockApplicationPolicyEnforcer!
    var mockLaunchAtLoginManager: MockLaunchAtLoginManager!
    var mockDefaults: UserDefaults!
    
    override func setUp() {
        super.setUp()
        // Use a temporary UserDefaults suite to avoid polluting actual settings
        mockDefaults = UserDefaults(suiteName: "SettingsVisibilityTests")
        mockDefaults.removePersistentDomain(forName: "SettingsVisibilityTests")
        
        mockEnforcer = MockApplicationPolicyEnforcer()
        mockLaunchAtLoginManager = MockLaunchAtLoginManager()
        service = SettingsService(
            policyEnforcer: mockEnforcer,
            launchAtLoginManager: mockLaunchAtLoginManager,
            userDefaults: mockDefaults
        )
    }
    
    override func tearDown() {
        mockDefaults.removePersistentDomain(forName: "SettingsVisibilityTests")
        service = nil
        mockEnforcer = nil
        mockLaunchAtLoginManager = nil
        super.tearDown()
    }

    func testDefaultVisibilityShowsDockOnlyAndQuitsOnClose() {
        XCTAssertFalse(service.settings.showInMenuBar)
        XCTAssertTrue(service.settings.showInDock)
        XCTAssertFalse(service.settings.keepRunningOnClose)
    }

    func testInitialPolicySync() {
        // Given default settings (showInDock = true)
        
        // Wait for async dispatch
        let expectation = XCTestExpectation(description: "Policy updated")
        DispatchQueue.main.async {
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 1.0)
        
        XCTAssertEqual(mockEnforcer.lastPolicy, .regular)
        XCTAssertEqual(mockEnforcer.activateCalledCount, 1)
    }
    
    func testToggleDockUpdatesPolicy() {
        service.set(showInMenuBar: true)

        // When setting showInDock = false
        service.set(showInDock: false)
        
        // Wait for async dispatch
        let expectation = XCTestExpectation(description: "Policy updated to accessory")
        DispatchQueue.main.async {
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 1.0)
        
        XCTAssertEqual(mockEnforcer.lastPolicy, .accessory)
        
        // When setting showInDock = true
        service.set(showInDock: true)
        
        let expectation2 = XCTestExpectation(description: "Policy updated to regular")
        DispatchQueue.main.async {
            expectation2.fulfill()
        }
        wait(for: [expectation2], timeout: 1.0)
        
        XCTAssertEqual(mockEnforcer.lastPolicy, .regular)
    }

    func testResetToDefaults_ReappliesActivationPolicy() {
        // Given
        service.set(showInMenuBar: true)
        service.set(showInDock: false)
        let hideExpectation = XCTestExpectation(description: "Policy updated to accessory")
        DispatchQueue.main.async { hideExpectation.fulfill() }
        wait(for: [hideExpectation], timeout: 1.0)
        XCTAssertEqual(mockEnforcer.lastPolicy, .accessory)

        // When
        service.resetToDefaults()
        let resetExpectation = XCTestExpectation(description: "Policy reset to regular")
        DispatchQueue.main.async { resetExpectation.fulfill() }
        wait(for: [resetExpectation], timeout: 1.0)

        // Then
        XCTAssertTrue(service.settings.showInDock)
        XCTAssertEqual(mockEnforcer.lastPolicy, .regular)
    }

    func testLaunchAtLoginFailureRevertsAndPersistsPreviousValue() {
        mockLaunchAtLoginManager.shouldThrow = true

        service.set(startWithSystem: true)

        XCTAssertFalse(service.settings.startWithSystem)
        XCTAssertEqual(mockLaunchAtLoginManager.requestedValues, [true])

        let reloadedService = SettingsService(
            policyEnforcer: mockEnforcer,
            launchAtLoginManager: mockLaunchAtLoginManager,
            userDefaults: mockDefaults
        )
        XCTAssertFalse(reloadedService.settings.startWithSystem)
    }

    func testLaunchAtLoginSuccessPersistsRequestedValue() {
        service.set(startWithSystem: true)

        XCTAssertTrue(service.settings.startWithSystem)
        XCTAssertEqual(mockLaunchAtLoginManager.requestedValues, [true])

        let reloadedService = SettingsService(
            policyEnforcer: mockEnforcer,
            launchAtLoginManager: mockLaunchAtLoginManager,
            userDefaults: mockDefaults
        )
        XCTAssertTrue(reloadedService.settings.startWithSystem)
    }

    func testPreventZombieState_DisableDock_WhenMenuBarHidden() {
        // Given Menu Bar is hidden
        service.set(showInMenuBar: false)
        XCTAssertFalse(service.settings.showInMenuBar)
        
        // Create baseline policy (dock is shown)
        service.set(showInDock: true)
        let expectationBaseline = XCTestExpectation(description: "Baseline setup")
        DispatchQueue.main.async { expectationBaseline.fulfill() }
        wait(for: [expectationBaseline], timeout: 1.0)
        
        mockEnforcer.lastPolicy = nil // Reset to detect change
        
        // When attempting to disable Dock
        service.set(showInDock: false)
        
        // Then Dock should still be enabled (prevented)
        XCTAssertTrue(service.settings.showInDock)
        
        // Wait to verify no policy change dispatch occurred (or if it did, it stayed regular)
        let expectation = XCTestExpectation(description: "Validation check")
        DispatchQueue.main.async { expectation.fulfill() }
        wait(for: [expectation], timeout: 1.0)
        
        // Policy should not have changed to .accessory
        if let policy = mockEnforcer.lastPolicy {
             XCTAssertNotEqual(policy, .accessory)
        }
    }
    
    func testPreventZombieState_DisableMenuBar_WhenDockHidden() {
        // Given Dock is hidden
        service.set(showInMenuBar: true)
        service.set(showInDock: false)
        
        let expectationBaseline = XCTestExpectation(description: "Baseline setup")
        DispatchQueue.main.async { expectationBaseline.fulfill() }
        wait(for: [expectationBaseline], timeout: 1.0)
        
        XCTAssertFalse(service.settings.showInDock)
        
        // When attempting to disable Menu Bar
        service.set(showInMenuBar: false)
        
        // Then Menu Bar should still be enabled (prevented)
        XCTAssertTrue(service.settings.showInMenuBar)
    }
    
    func testDisablingMenuBar_ForcesStayOpenToFalse() {
        service.set(showInMenuBar: true)
        service.set(keepRunningOnClose: true)
        
        // Verify setup is correct
        XCTAssertTrue(service.settings.showInMenuBar)
        XCTAssertTrue(service.settings.keepRunningOnClose)
        
        service.set(showInMenuBar: false)
        
        XCTAssertFalse(
            service.settings.keepRunningOnClose,
            "Disabling Menu Bar must auto-disable 'Keep Running' to prevent hidden zombie app."
        )
    }
    
    func testEnableKeepRunning_AutoEnablesMenuBar_WhenHidden() {
        // Given: Menu Bar is OFF (and Dock is ON to be safe)
        service.set(showInDock: true)
        service.set(showInMenuBar: false)
        
        // Ensure baseline
        XCTAssertFalse(service.settings.showInMenuBar)
        XCTAssertFalse(service.settings.keepRunningOnClose)
        
        // When: User enables "Keep Running"
        service.set(keepRunningOnClose: true)
        
        // Then:
        // 1. Keep Running should successfully turn ON
        XCTAssertTrue(service.settings.keepRunningOnClose)
        
        // 2. Menu Bar should AUTOMATICALLY turn ON
        XCTAssertTrue(
            service.settings.showInMenuBar,
            "Enabling 'Keep Running' should automatically force Menu Bar ON."
        )
    }
}
