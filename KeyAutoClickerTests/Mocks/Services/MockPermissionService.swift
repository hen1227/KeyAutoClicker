//
//  MockPermissionService.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/7/25.
//

@testable import KeyAutoClicker
import Foundation
import Combine
import XCTest

@MainActor
final class MockPermissionService: PermissionServiceProtocol {
    
    // MARK: - Controllable Publishers
    
    let hasAccessibilityPermissionSubject = CurrentValueSubject<Bool, Never>(false)
    let permissionErrorSubject = CurrentValueSubject<PermissionError?, Never>(nil)

    var hasAccessibilityPermissionPublisher: AnyPublisher<Bool, Never> {
        hasAccessibilityPermissionSubject.eraseToAnyPublisher()
    }
    
    var permissionErrorPublisher: AnyPublisher<PermissionError?, Never> {
        permissionErrorSubject.eraseToAnyPublisher()
    }

    // MARK: - Protocol State
    
    var hasAccessibilityPermission: Bool {
        hasAccessibilityPermissionSubject.value
    }
    
    /// Controllable property for `isProcessTrusted`
    var mockIsProcessTrusted: Bool = false
    var isProcessTrusted: Bool {
        isProcessTrustedCheckCount += 1
        return mockIsProcessTrusted
    }
    
    var lastPermissionCheck: Date?
    
    /// Controllable property for `shouldRefreshPermissionStatus`
    var mockShouldRefresh: Bool = false
    var shouldRefreshPermissionStatus: Bool {
        return mockShouldRefresh
    }
    
    var timeSinceLastCheck: TimeInterval?
    
    /// Controllable property for `isFirstPermissionRequest`
    var mockIsFirstPermissionRequest: Bool = false
    var isFirstPermissionRequest: Bool {
        return mockIsFirstPermissionRequest
    }

    // MARK: - Testable Properties
    
    var hasAccessibilityPermissionAsyncCallCount = 0
    var requestPermissionCallCount = 0
//    var startMonitoringCallCount = 0
    var stopMonitoringCallCount = 0
    var openAccessibilityPreferencesCallCount = 0
    var canMonitorInputCallCount = 0
    var canSimulateInputCallCount = 0
    var refreshPermissionStatusCallCount = 0
    var isProcessTrustedCheckCount = 0
    
    /// Set this to control the return value of `requestAccessibilityPermission`
    var mockRequestPermissionResult: Bool = false
    
    // MARK: - Protocol Methods
    
    func hasAccessibilityPermission() async -> Bool {
        hasAccessibilityPermissionAsyncCallCount += 1
        return hasAccessibilityPermissionSubject.value
    }
    
    @discardableResult
    func requestAccessibilityPermission(showPrompt: Bool) async -> Bool {
        requestPermissionCallCount += 1
        // Simulate the real behavior: update the publisher
        hasAccessibilityPermissionSubject.send(mockRequestPermissionResult)
        return mockRequestPermissionResult
    }
    
    @discardableResult
    func requestAccessibilityPermission() async -> Bool {
        await requestAccessibilityPermission(showPrompt: true)
    }
    
    func stopMonitoring() {
        stopMonitoringCallCount += 1
    }
    
    func openAccessibilityPreferences() {
        openAccessibilityPreferencesCallCount += 1
    }
    
    func canMonitorInput() -> Bool {
        canMonitorInputCallCount += 1
        return hasAccessibilityPermissionSubject.value
    }
    
    func canSimulateInput() -> Bool {
        canSimulateInputCallCount += 1
        return hasAccessibilityPermissionSubject.value
    }
    
    func refreshPermissionStatus() async {
        refreshPermissionStatusCallCount += 1
        // In a test, you would manually send a new value to
        // `hasAccessibilityPermissionSubject` right after calling this
        // to simulate a status update.
    }
    
    // MARK: - Test Helper
    
    /// Call this in your test's `setUp()`
    func reset() {
        hasAccessibilityPermissionSubject.send(false)
        permissionErrorSubject.send(nil)
        
        lastPermissionCheck = nil
        timeSinceLastCheck = nil
        mockIsProcessTrusted = false
        mockShouldRefresh = false
        mockRequestPermissionResult = false
        mockIsFirstPermissionRequest = false
        
        hasAccessibilityPermissionAsyncCallCount = 0
        requestPermissionCallCount = 0
        stopMonitoringCallCount = 0
        openAccessibilityPreferencesCallCount = 0
        canMonitorInputCallCount = 0
        canSimulateInputCallCount = 0
        refreshPermissionStatusCallCount = 0
        isProcessTrustedCheckCount = 0
    }
}
