//
//  MacroExecutorServiceTests.swift
//  KeyAutoClickerTests
//
//  Created by Henry Abrahamsen on 11/09/25.
//

import XCTest
import Combine
import AppKit
@testable import KeyAutoClicker

@MainActor
class MacroExecutorServiceTests: XCTestCase {
    
    // MARK: - Properties
    
    var mockNotificationService: MockNotificationService!
    var mockSoundService: MockSoundService!
    var mockSettingsService: MockSettingsService!
    var mockPermissionService: MockPermissionService!
    var mockEventPoster: MockEventPoster!
    var mockDelayer: MockAsyncDelayer!
    var mockScreenInfo: MockScreenInfo!
    var mockMouseInfo: MockMouseInfoProvider!
    var mockRandomProvider: MockRandomNumberProvider!
    var mockModifierMonitor: MockModifierFlagMonitor!
    
    var cancellables: Set<AnyCancellable>!
    
    // MARK: - Setup & Teardown
    
    override func setUp() async throws {
        try await super.setUp()
        
        mockNotificationService = MockNotificationService()
        mockSoundService = MockSoundService()
        mockSettingsService = MockSettingsService()
        mockPermissionService = MockPermissionService()
        mockEventPoster = MockEventPoster()
        mockDelayer = MockAsyncDelayer()
        mockScreenInfo = MockScreenInfo()
        mockMouseInfo = MockMouseInfoProvider()
        mockRandomProvider = MockRandomNumberProvider()
        mockModifierMonitor = MockModifierFlagMonitor()
        
        cancellables = []
        
        await resetMocks()
    }
    
    override func tearDown() async throws {
        await resetMocks()
        cancellables = nil
        try await super.tearDown()
    }
    
    // MARK: - Test Helper Methods
    
    private func createTestMacro(
        id: UUID = UUID(),
        name: String = "Test Macro",
        action: AnyMacroAction? = nil,
        delay: Double = 100,
        repeatCount: Int = 1,
        randomDelay: Bool = false,
        randomDelayRange: ClosedRange<Double> = 0.5...1.5,
        keyShortcut: KeyShortcut = KeyShortcut(key: "a", modifiers: [.shift], keyCode: 0),
        soundOnStart: String? = "No Sound",
        soundOnClick: String? = "No Sound",
        notificationPersistence: NotificationPersistence = .startAndEnd
    ) -> Macro {
        let defaultAction = AnyMacroAction(MouseClickAction())
        
        return Macro(
            id: id,
            name: name,
            isEnabled: true,
            action: action ?? defaultAction,
            shortcut: keyShortcut,
            delay: delay,
            randomDelay: randomDelay,
            randomDelayRange: randomDelayRange,
            repeatCount: repeatCount,
            notificationPersistence: notificationPersistence,
            soundOnClick: soundOnClick ?? "No Sound",
            soundOnStart: soundOnStart ?? "No Sound"
        )
    }
    
    // MARK: - Execution Start Tests
    
    func testExecuteMacro_StartsExecution() async {
        // Given
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let macro = createTestMacro()
        
        // When
        let executionTask = await sut.executeMacro(macro)
        
        // Wait for the task to reach its first sleep
        await mockDelayer.waitForSleeps(count: 1)
        
        // Then - macro is active and waiting at initial delay
        XCTAssertTrue(sut.isActive(macro))
        XCTAssertEqual(mockNotificationService.showPopupCallCount, 1)
        XCTAssertEqual(mockSoundService.playSoundCallCount, 1)
        
        let sleepCount = await mockDelayer.sleepCalls.count
        XCTAssertEqual(sleepCount, 1)
        
        // Resume the initial delay and let task complete
        await mockDelayer.resumeNextSleep()
        await executionTask?.value
        
        // Macro has finished
        XCTAssertFalse(sut.isActive(macro))
        XCTAssertEqual(mockNotificationService.showPopupCallCount, 2) // Start + Stop
        XCTAssertEqual(mockSoundService.playSoundCallCount, 2) // Start + 1 click
    }
    
    func testExecuteMacro_WithoutPermission_RequestsPermission() async {
        // Given
        mockPermissionService.hasAccessibilityPermissionSubject.send(false)
        let sut = createService()
        let macro = createTestMacro()
        
        // When
        let executionTask = await sut.executeMacro(macro)
        
        // Then
        XCTAssertEqual(mockPermissionService.requestPermissionCallCount, 1)
        XCTAssertFalse(sut.isActive(macro))
        
        let sleepCount = await mockDelayer.sleepCalls.count
        XCTAssertEqual(sleepCount, 0)
        XCTAssertNil(executionTask)
    }
    
    // MARK: - Stop Tests
    
    func testStopMacro_StopsExecution() async {
        // Given
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let macro = createTestMacro(repeatCount: -1)
        
        let executionTask = await sut.executeMacro(macro)
        
        // Wait for and resume initial delay
        await mockDelayer.waitAndResumeNextSleep()
        
        // Wait for loop delay (task ran one iteration)
        await mockDelayer.waitForSleeps(count: 2)
        
        XCTAssertTrue(sut.isActive(macro))
        let continuationsCount = await mockDelayer.continuations.count
        XCTAssertEqual(continuationsCount, 1)
        
        // When
        sut.stopMacro(macro)
        
        // Resume the pending sleep so the cancelled task can exit
        await mockDelayer.resumeNextSleep()
        
        // Then
        await executionTask?.value
        XCTAssertFalse(sut.isActive(macro))
        XCTAssertEqual(mockNotificationService.lastDismissedPopupID, macro.id)
        
        let finalContinuationsCount = await mockDelayer.continuations.count
        XCTAssertEqual(finalContinuationsCount, 0)
    }
    
    func testStopAllMacros_StopsAllExecutions() async {
        // Given
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let macro1 = createTestMacro(repeatCount: -1)
        let macro2 = createTestMacro(repeatCount: -1)
        
        let executionTask1 = await sut.executeMacro(macro1)
        let executionTask2 = await sut.executeMacro(macro2)
        
        // Wait for both to reach initial delays (2 sleeps)
        await mockDelayer.waitForSleeps(count: 2)
        
        // Resume both initial delays
        await mockDelayer.resumeNextSleep()
        await mockDelayer.resumeNextSleep()
        
        // Wait for both to reach loop delays (4 total sleeps)
        await mockDelayer.waitForSleeps(count: 4)
        
        XCTAssertTrue(sut.isActive(macro1))
        XCTAssertTrue(sut.isActive(macro2))
        
        let continuationsCount = await mockDelayer.continuations.count
        XCTAssertEqual(continuationsCount, 2)
        
        // When
        sut.stopAllMacros()
        
        // Resume pending sleeps so cancelled tasks can wake up and exit
        await mockDelayer.resumeNextSleep()
        await mockDelayer.resumeNextSleep()
        
        await executionTask1?.value
        await executionTask2?.value
        
        // Then
        XCTAssertFalse(sut.isActive(macro1))
        XCTAssertFalse(sut.isActive(macro2))
        XCTAssertEqual(mockNotificationService.dismissAllPopupsCallCount, 1)
        
        let finalContinuationsCount = await mockDelayer.continuations.count
        XCTAssertEqual(finalContinuationsCount, 0)
    }
    
    // MARK: - Mouse Click Tests
    
    func testMouseClick_PostsCorrectEvents() async {
        // Given
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let action = MouseClickAction(
            clickType: .left,
            clickCount: 1,
            exactPosition: CGPoint(x: 50, y: 100)
        )
        let macro = createTestMacro(action: AnyMacroAction(action))
        
        // When
        let executionTask = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep()
        await executionTask?.value
        
        // Then
        XCTAssertEqual(mockEventPoster.mouseDownEvents.count, 1)
        XCTAssertEqual(mockEventPoster.mouseUpEvents.count, 1)
        XCTAssertEqual(mockEventPoster.mouseDownEvents.first?.position, CGPoint(x: 50, y: 100))
        XCTAssertEqual(mockEventPoster.mouseDownEvents.first?.button, .left)
    }
    
    func testMouseClick_WithDifferentScreenHeights_UsesPrimaryScreenForConversion() async {
        // Given
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        
        // Setup mock screens using a subclass that allows setting the frame
        let primaryScreen = MockNSScreen(frame: NSRect(x: 0, y: 0, width: 1440, height: 900))
        
        // We will simulate that primaryScreen returns the 900h screen
        mockScreenInfo.primaryScreenResult = primaryScreen
        
        // Let's say mouse is at (100, 100) from top-left of primary screen.
        mockMouseInfo.mouseLocation = CGPoint(x: 100, y: 100)
        
        let action = MouseClickAction(
            clickType: .left,
            exactPosition: nil, // Forces calculation
            moveMouse: false
        )
        let macro = createTestMacro(action: AnyMacroAction(action))
        
        // When
        let executionTask = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep()
        await executionTask?.value
        
        // Then
        XCTAssertEqual(mockEventPoster.mouseDownEvents.count, 1)
        let eventPos = mockEventPoster.mouseDownEvents.first?.position
        
        // Expected: 900 - 100 = 800
        // If it used the "wrong" screen (simulated 2160 height), it would be 2060.
        XCTAssertEqual(eventPos?.y, 800, "Should use primary screen height (900) for inversion")
    }
    
    func testMouseClick_WithMultipleClicks_PostsCorrectCount() async {
        // Given
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let action = MouseClickAction(
            clickType: .right,
            clickCount: 3,
            exactPosition: .init(x: 100, y: 100)
        )
        let macro = createTestMacro(action: AnyMacroAction(action))
        
        // When
        let executionTask = await sut.executeMacro(macro)
        
        // Initial delay
        await mockDelayer.waitAndResumeNextSleep()
        
        // First click executes, then hits click delay
        await mockDelayer.waitForSleeps(count: 2)
        XCTAssertEqual(mockEventPoster.mouseDownEvents.count, 1)
        
        let firstClickDelay = await mockDelayer.sleepCalls.last
        XCTAssertEqual(firstClickDelay, 50_000_000)
        await mockDelayer.resumeNextSleep()
        
        // Second click executes, then hits click delay
        await mockDelayer.waitForSleeps(count: 3)
        XCTAssertEqual(mockEventPoster.mouseDownEvents.count, 2)
        
        let secondClickDelay = await mockDelayer.sleepCalls.last
        XCTAssertEqual(secondClickDelay, 50_000_000)
        await mockDelayer.resumeNextSleep()
        
        // Third click executes, task completes
        await executionTask?.value
        
        // Then
        XCTAssertEqual(mockEventPoster.mouseDownEvents.count, 3)
        XCTAssertEqual(mockEventPoster.mouseUpEvents.count, 3)
        XCTAssertEqual(mockEventPoster.mouseDownEvents[0].clickState, 1)
        XCTAssertEqual(mockEventPoster.mouseDownEvents[1].clickState, 2)
        XCTAssertEqual(mockEventPoster.mouseDownEvents[2].clickState, 3)
    }
    
    func testMouseClick_WithMovement_AppliesRandomOffsetAndYInversion() async {
        // Given
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        mockMouseInfo.mouseLocation = CGPoint(x: 100, y: 200)
        mockRandomProvider.randomValues = [0.5, 0.8]
        
        let sut = createService()
        let action = MouseClickAction(
            clickType: .left,
            moveMouse: true,
            moveRange: -10...10
        )
        let macro = createTestMacro(action: AnyMacroAction(action))
        
        // When
        let executionTask = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep()
        await executionTask?.value
        
        // Then
        XCTAssertEqual(mockEventPoster.mouseDownEvents.count, 1)
        XCTAssertEqual(Double(mockEventPoster.mouseDownEvents.first!.position.x), 100.0, accuracy: 0.001)
        XCTAssertEqual(Double(mockEventPoster.mouseDownEvents.first!.position.y), 206.0, accuracy: 0.001)
    }
    
    func testMouseClick_MouseUpOnly_OnlyPostsMouseUp() async {
        // Given
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let action = MouseClickAction(
            clickType: .left,
            isMouseUpOnly: true
        )
        let macro = createTestMacro(action: AnyMacroAction(action))
        
        // When
        let executionTask = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep()
        await executionTask?.value
        
        // Then
        XCTAssertEqual(mockEventPoster.mouseDownEvents.count, 0)
        XCTAssertEqual(mockEventPoster.mouseUpEvents.count, 1)
    }
    
    func testMouseClick_PartialClick_OnlyPostsMouseDown() async {
        // Given
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let action = MouseClickAction(
            clickType: .left,
            isPartialClick: true
        )
        let macro = createTestMacro(action: AnyMacroAction(action))
        
        // When
        let executionTask = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep()
        await executionTask?.value
        
        // Then
        XCTAssertEqual(mockEventPoster.mouseDownEvents.count, 1)
        XCTAssertEqual(mockEventPoster.mouseUpEvents.count, 0)
    }
    
    // MARK: - Keyboard Tests
    
    func testKeyPress_PostsCorrectEvents() async {
        // Given
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let keyShortcut = KeyShortcut(key: "a", modifiers: [.command, .shift], keyCode: 0)
        let action = KeyPressAction(
            simulatedKey: keyShortcut
        )
        let macro = createTestMacro(action: AnyMacroAction(action))
        
        // When
        let executionTask = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep()
        await executionTask?.value
        
        // Then
        XCTAssertEqual(mockEventPoster.keyDownEvents.count, 1)
        XCTAssertEqual(mockEventPoster.keyUpEvents.count, 1)
        XCTAssertEqual(mockEventPoster.keyDownEvents.first?.virtualKey, keyShortcut.keyCode)
        XCTAssertTrue(mockEventPoster.keyDownEvents.first!.flags.contains(.maskCommand))
        XCTAssertTrue(mockEventPoster.keyDownEvents.first!.flags.contains(.maskShift))
    }
    
    // MARK: - Repeat and Loop Tests
    
    func testRepeatCount_ExecutesCorrectNumberOfTimes() async {
        // Given
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let macro = createTestMacro(delay: 10, repeatCount: 3)
        
        // When
        let executionTask = await sut.executeMacro(macro)
        
        // Iteration 1: initial delay
        await mockDelayer.waitForSleeps(count: 1)
        await mockDelayer.resumeNextSleep()
        
        // Wait for click to execute
        await mockDelayer.waitForSleeps(count: 2)
        XCTAssertEqual(mockEventPoster.mouseDownEvents.count, 1)
        
        // Iteration 2: loop delay
        await mockDelayer.resumeNextSleep()
        await mockDelayer.waitForSleeps(count: 3)
        XCTAssertEqual(mockEventPoster.mouseDownEvents.count, 2)
        
        // Iteration 3: loop delay
        await mockDelayer.resumeNextSleep()
        await executionTask?.value
        
        // Then
        XCTAssertEqual(mockEventPoster.mouseDownEvents.count, 3)
        XCTAssertEqual(mockEventPoster.mouseUpEvents.count, 3)
        XCTAssertEqual(mockSoundService.playSoundCallCount, 4) // 1 start + 3 clicks
        
        let finalSleepCount = await mockDelayer.sleepCalls.count
        XCTAssertEqual(finalSleepCount, 3)
    }
    
    func testInfiniteRepeat_ContinuesUntilStopped() async {
        // Given
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let macro = createTestMacro(delay: 10, repeatCount: -1)
        
        // When
        let executionTask = await sut.executeMacro(macro)
        
        // Iteration 1
        await mockDelayer.waitAndResumeNextSleep()
        await mockDelayer.waitForSleeps(count: 2)
        XCTAssertEqual(mockEventPoster.mouseDownEvents.count, 1)
        
        // Iteration 2
        await mockDelayer.resumeNextSleep()
        await mockDelayer.waitForSleeps(count: 3)
        XCTAssertEqual(mockEventPoster.mouseDownEvents.count, 2)
        
        // Iteration 3
        await mockDelayer.resumeNextSleep()
        await mockDelayer.waitForSleeps(count: 4)
        XCTAssertEqual(mockEventPoster.mouseDownEvents.count, 3)
        
        XCTAssertTrue(sut.isActive(macro))
        
        // Stop the macro
        sut.stopMacro(macro)
        
        // Resume the pending sleep so the cancelled task can wake up and exit
        await mockDelayer.resumeNextSleep()
        
        await executionTask?.value
        
        // Then
        XCTAssertEqual(mockEventPoster.mouseDownEvents.count, 3)
        XCTAssertFalse(sut.isActive(macro))
    }
    
    // MARK: - Delay Tests
    
    func testDelay_AppliesCorrectDelay() async {
        // Given
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let macro = createTestMacro(delay: 200, repeatCount: 2)
        
        // When
        let executionTask = await sut.executeMacro(macro)
        
        await mockDelayer.waitAndResumeNextSleep()
        await mockDelayer.waitAndResumeNextSleep()
        await executionTask?.value
        
        // Then
        let expectedSleeps: [UInt64] = [200_000_000, 200_000_000]
        let actualSleeps = await mockDelayer.sleepCalls
        XCTAssertEqual(actualSleeps, expectedSleeps)
    }
    
    func testRandomDelay_AppliesRandomMultiplier() async {
        // Given
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        mockRandomProvider.randomValues = [1.2]
        let sut = createService()
        let macro = createTestMacro(
            delay: 100,
            repeatCount: 2,
            randomDelay: true,
            randomDelayRange: 0.5...1.5
        )
        
        // When
        let executionTask = await sut.executeMacro(macro)
        
        // Initial delay (should be 100ms, no random on first)
        await mockDelayer.waitForSleeps(count: 1)
        let firstSleep = await mockDelayer.sleepCalls.first
        XCTAssertEqual(firstSleep, 100_000_000)
        await mockDelayer.resumeNextSleep()
        
        // Loop delay (should be 120ms = 100 * 1.2)
        await mockDelayer.waitForSleeps(count: 2)
        let lastSleep = await mockDelayer.sleepCalls.last
        XCTAssertEqual(lastSleep, 170_000_000)
        await mockDelayer.resumeNextSleep()
        
        await executionTask?.value
        
        // Then
        let expectedSleepCalls: [UInt64] = [100_000_000, 170_000_000]
        let actualSleepCalls = await mockDelayer.sleepCalls
        XCTAssertEqual(actualSleepCalls, expectedSleepCalls)
    }
    
    // MARK: - Modifier Flag Tests
    
    func testMouseClick_WithSystemModifier_PostsEventWithFlag() async {
        // Given
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        mockModifierMonitor.currentFlags = [.maskShift]
        let sut = createService()
        let action = MouseClickAction(exactPosition: .zero)
        let macro = createTestMacro(action: AnyMacroAction(action))
        
        // When
        let executionTask = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep()
        await executionTask?.value
        
        // Then
        XCTAssertEqual(mockEventPoster.mouseDownEvents.count, 1)
        XCTAssertEqual(mockEventPoster.mouseUpEvents.count, 1)
        XCTAssertTrue(mockEventPoster.mouseDownEvents.first!.flags.contains(.maskShift))
        XCTAssertTrue(mockEventPoster.mouseUpEvents.first!.flags.contains(.maskShift))
    }
    
    func testKeyPress_WithSystemModifier_PostsEventWithCombinedFlags() async {
        // Given
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        mockModifierMonitor.currentFlags = [.maskCommand]
        let sut = createService()
        
        let keyShortcut = KeyShortcut(key: "a", modifiers: [.shift, .option], keyCode: 0)
        let action = KeyPressAction(
            simulatedKey: keyShortcut
        )
        let macro = createTestMacro(action: AnyMacroAction(action))
        
        // When
        let executionTask = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep()
        await executionTask?.value
        
        // Then
        XCTAssertEqual(mockEventPoster.keyDownEvents.count, 1)
        let flags = mockEventPoster.keyDownEvents.first!.flags
        
        XCTAssertTrue(flags.contains(.maskCommand), "Failed to include system 'Command' flag")
        XCTAssertTrue(flags.contains(.maskShift), "Failed to include macro 'Shift' flag")
        XCTAssertTrue(flags.contains(.maskAlternate), "Failed to include macro 'Option' flag")
    }
    
    func testKeyPress_WithoutSystemModifier_PostsEventWithOnlyMacroFlags() async {
        // Given
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        mockModifierMonitor.currentFlags = []
        let sut = createService()
        
        let keyShortcut = KeyShortcut(key: "c", modifiers: [.control], keyCode: 8)
        let action = KeyPressAction(
            simulatedKey: keyShortcut
        )
        let macro = createTestMacro(action: AnyMacroAction(action))
        
        // When
        let executionTask = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep()
        await executionTask?.value
        
        // Then
        XCTAssertEqual(mockEventPoster.keyDownEvents.count, 1)
        let flags = mockEventPoster.keyDownEvents.first!.flags
        
        XCTAssertTrue(flags.contains(.maskControl))
        XCTAssertFalse(flags.contains(.maskCommand))
        XCTAssertFalse(flags.contains(.maskShift))
        XCTAssertFalse(flags.contains(.maskAlternate))
    }
    
    // MARK: - Notification Tests
    
    func testNotificationPersistence_StartAndEnd_ShowsBothNotifications() async {
        // Given
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let macro = createTestMacro(notificationPersistence: .startAndEnd)
        
        // When
        let executionTask = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep()
        await executionTask?.value
        
        // Then
        XCTAssertEqual(mockNotificationService.showPopupCallCount, 2)
        
        // Use activeNotificationsSubject.value to check the history if we were tracking it, 
        // but since the mock overwrites lastShownNotification, we can only check the last one easily without expanding the mock.
        // However, we know there were 2 calls. Ideally we'd check both.
        // Let's rely on the fact that the last one is the "Stopped" one.
        XCTAssertTrue(mockNotificationService.lastShownNotification?.title.contains("Stopped") ?? false)
        XCTAssertEqual(mockNotificationService.lastShownNotification?.duration, 1.5)
    }
    
    func testNotificationPersistence_WhileRunning_ShowsPersistentNotification() async {
        // Given
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let macro = createTestMacro(notificationPersistence: .whileRunning)
        
        // When
        let executionTask = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep()
        await executionTask?.value
        
        // Then
        XCTAssertEqual(mockNotificationService.showPopupCallCount, 1)
        XCTAssertEqual(mockNotificationService.lastShownNotification?.duration, 0)
    }
    
    func testNotificationPersistence_None_ShowsNoNotifications() async {
        // Given
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let macro = createTestMacro(notificationPersistence: .none)
        
        // When
        let executionTask = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep()
        await executionTask?.value
        
        // Then
        XCTAssertEqual(mockNotificationService.showPopupCallCount, 0)
    }
    
    func testNotificationPersistence_WhileRunning_DismissesOnCompletion() async {
        // Given
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        // Finite repeat count so it finishes naturally
        let macro = createTestMacro(
            repeatCount: 2,
            notificationPersistence: .whileRunning
        )
        
        // When
        let executionTask = await sut.executeMacro(macro)
        
        // Let it run to completion
        await mockDelayer.waitAndResumeNextSleep() // Initial delay
        await mockDelayer.waitAndResumeNextSleep() // Loop delay 1 for the first iteration (after checking if it should continue)
        
        await executionTask?.value
        
        // Then
        // Should have shown start notification
        XCTAssertEqual(mockNotificationService.showPopupCallCount, 1)
        // Should have dismissed it when done
        XCTAssertEqual(mockNotificationService.dismissPopupCallCount, 1)
        XCTAssertEqual(mockNotificationService.lastDismissedPopupID, macro.id)
    }
    
    // MARK: - Sound Tests
    
    func testSounds_PlaysStartAndClickSounds() async {
        // Given
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let macro = createTestMacro(
            repeatCount: 2,
            soundOnStart: "start.wav",
            soundOnClick: "click.wav"
        )
        
        // When
        let executionTask = await sut.executeMacro(macro)
        
        // Initial delay, then first click
        await mockDelayer.waitAndResumeNextSleep()
        
        // Loop delay, then second click
        await mockDelayer.waitAndResumeNextSleep()
        
        await executionTask?.value
        
        // Then
        XCTAssertEqual(mockSoundService.playSoundCallCount, 3) // 1 start + 2 clicks
        XCTAssertEqual(mockSoundService.soundNamesPlayed[0], "start.wav")
        XCTAssertEqual(mockSoundService.soundNamesPlayed[1], "click.wav")
        XCTAssertEqual(mockSoundService.soundNamesPlayed[2], "click.wav")
    }
    
    // MARK: - Publisher Tests
    
    func testActiveExecutionsPublisher_PublishesStateChanges() async {
        // Given
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        var publishedStates: [[UUID: Bool]] = []
        
        let expectation = XCTestExpectation(description: "Publisher emits 3 states")
        expectation.expectedFulfillmentCount = 3
        
        sut.activeExecutionsPublisher
            .receive(on: DispatchQueue.main)
            .sink { state in
                publishedStates.append(state)
                expectation.fulfill()
            }
            .store(in: &cancellables)
        
        let macro = createTestMacro()
        
        // When
        let executionTask = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep()
        await executionTask?.value
        
        // Wait for publisher to deliver
        await fulfillment(of: [expectation], timeout: 2.0)
        
        // Then
        XCTAssertEqual(publishedStates.count, 3)
        XCTAssertTrue(publishedStates[0].isEmpty)
        XCTAssertEqual(publishedStates[1][macro.id], true)
        XCTAssertEqual(publishedStates[2][macro.id], false)
    }
    
    // MARK: - Edge Cases
    
    func testMultipleMacros_CanRunSimultaneously() async {
        // Given
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let macro1 = createTestMacro(repeatCount: -1)
        let macro2 = createTestMacro(repeatCount: -1)
        
        // When
        let executionTask1 = await sut.executeMacro(macro1)
        let executionTask2 = await sut.executeMacro(macro2)
        
        // Wait for both to hit their initial delays
        await mockDelayer.waitForSleeps(count: 2)
        
        // Resume both initial delays
        await mockDelayer.resumeNextSleep()
        await mockDelayer.resumeNextSleep()
        
        // Wait for both to hit their loop delays
        await mockDelayer.waitForSleeps(count: 4)
        
        // Then
        XCTAssertTrue(sut.isActive(macro1))
        XCTAssertTrue(sut.isActive(macro2))
        
        let continuationsCount = await mockDelayer.continuations.count
        XCTAssertEqual(continuationsCount, 2)
        
        // Cleanup
        sut.stopAllMacros()
        await mockDelayer.reset()
        
        await executionTask1?.value
        await executionTask2?.value
        
        XCTAssertFalse(sut.isActive(macro1))
        XCTAssertFalse(sut.isActive(macro2))
        
        let finalContinuationsCount = await mockDelayer.continuations.count
        XCTAssertEqual(finalContinuationsCount, 0)
    }
    
    func testCancellation_CleansUpProperly() async {
        // Given
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let macro = createTestMacro(delay: 10, repeatCount: -1)
        
        // When
        let executionTask = await sut.executeMacro(macro)
        
        // Initial delay
        await mockDelayer.waitAndResumeNextSleep()
        
        // Wait for first click to complete and hit loop delay
        await mockDelayer.waitForSleeps(count: 2)
        XCTAssertEqual(mockEventPoster.mouseDownEvents.count, 1)
        
        // Cancel
        sut.stopMacro(macro)
        await mockDelayer.resumeNextSleep()
        
        // Then
        XCTAssertFalse(sut.isActive(macro))
        XCTAssertEqual(mockEventPoster.mouseDownEvents.count, 1)
        
        let continuationsCount = await mockDelayer.continuations.count
        XCTAssertEqual(continuationsCount, 0)
    }
    
    // MARK: - Helper Methods
    
    private func resetMocks() async {
        await mockNotificationService.reset()
        await mockSoundService.reset()
        await mockPermissionService.reset()
        await mockEventPoster.reset()
        await mockDelayer.reset()
        await mockScreenInfo.reset()
        await mockMouseInfo.reset()
        await mockRandomProvider.reset()
        await mockModifierMonitor.reset()
    }
    
    private func createService() -> MacroExecutorService {
        return MacroExecutorService(
            notificationService: mockNotificationService,
            soundService: mockSoundService,
            settingsService: mockSettingsService,
            permissionService: mockPermissionService,
            modifierMonitor: mockModifierMonitor,
            eventService: mockEventPoster,
            delayer: mockDelayer,
            screenInfo: mockScreenInfo,
            mouseInfo: mockMouseInfo,
            randomNumberProvider: mockRandomProvider
        )
    }
}
