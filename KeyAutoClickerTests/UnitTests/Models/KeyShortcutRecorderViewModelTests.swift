//
//  KeyShortcutRecorderViewModelTests.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/28/25.
//

import XCTest
@testable import KeyAutoClicker

class KeyShortcutRecorderViewModelTests: XCTestCase {
    
    var viewModel: KeyShortcutRecorderViewModel!
    var mockMonitor: MockEventMonitor!
    
    override func setUp() {
        super.setUp()
        // Initialize with the Mock instead of the real System Monitor
        mockMonitor = MockEventMonitor()
        viewModel = KeyShortcutRecorderViewModel(eventMonitor: mockMonitor)
    }
    
    override func tearDown() {
        viewModel = nil
        mockMonitor = nil
        super.tearDown()
    }
    
    func testStartRecordingUpdateState() {
        // Given
        XCTAssertFalse(viewModel.isRecording)
        
        // When
        viewModel.startRecording { _ in }
        
        // Then
        XCTAssertTrue(viewModel.isRecording)
        XCTAssertTrue(mockMonitor.isMonitoring, "Monitor should be active")
    }
    
    func testStopRecordingUpdatesState() {
        // Given
        viewModel.startRecording { _ in }
        
        // When
        viewModel.stopRecording()
        
        // Then
        XCTAssertFalse(viewModel.isRecording)
        XCTAssertFalse(mockMonitor.isMonitoring, "Monitor should be inactive")
    }
    
    func testCapturesShortcutOnKeyUp() {
        // Given
        let expectation = XCTestExpectation(description: "Shortcut captured")
        var capturedShortcut: KeyShortcut?
        
        viewModel.startRecording { shortcut in
            capturedShortcut = shortcut
            expectation.fulfill()
        }
        
        // When: We simulate pressing "A"
        let fakeEvent = createFakeEvent(key: "a", keyCode: 0, type: .keyUp)
        mockMonitor.simulateEvent(fakeEvent)
        
        // Then
        wait(for: [expectation], timeout: 1.0)
        XCTAssertEqual(capturedShortcut?.key, "a")
        XCTAssertFalse(viewModel.isRecording, "Should stop recording after capture")
    }
    
    func testIgnoresKeyDown() {
        // Given
        var callbackFired = false
        viewModel.startRecording { _ in
            callbackFired = true
        }
        
        // When: We simulate Key DOWN (holding the key)
        let fakeEvent = createFakeEvent(key: "b", keyCode: 11, type: .keyDown)
        mockMonitor.simulateEvent(fakeEvent)
        
        // Then
        XCTAssertFalse(callbackFired, "Should not return shortcut on Key Down")
        XCTAssertTrue(viewModel.isRecording, "Should still be recording")
    }
    
    // MARK: - Helper to create fake NSEvents
    private func createFakeEvent(key: String, keyCode: UInt16, type: NSEvent.EventType) -> NSEvent {
        return NSEvent.keyEvent(
            with: type,
            location: .zero,
            modifierFlags: [], // You can add flags here like .command if needed
            timestamp: 0,
            windowNumber: 0,
            context: nil,
            characters: key,
            charactersIgnoringModifiers: key,
            isARepeat: false,
            keyCode: keyCode
        )!
    }
}
