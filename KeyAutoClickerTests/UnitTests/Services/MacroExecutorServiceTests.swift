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
    var mockClock: MockMonotonicClock!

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
        mockClock = MockMonotonicClock()
        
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
        emoji: String = "",
        action: AnyMacroAction? = nil,
        isEnabled: Bool = true,
        delay: Double = 100,
        repeatCount: Int = 1,
        randomDelay: Bool = false,
        randomDelayRange: ClosedRange<Double> = 0.5...1.5,
        keyShortcut: KeyShortcut = KeyShortcut(key: "a", modifiers: [.shift], keyCode: 0),
        soundOnStart: String? = SoundCatalog.noSoundID,
        soundOnClick: String? = SoundCatalog.noSoundID,
        notificationPersistence: NotificationPersistence = .startAndEnd,
        edgeLimits: EdgeLimits = .default
    ) -> Macro {
        let defaultAction = AnyMacroAction(MouseClickAction())

        return Macro(
            id: id,
            name: name,
            isEnabled: isEnabled,
            emoji: emoji,
            action: action ?? defaultAction,
            shortcut: keyShortcut,
            delay: delay,
            randomDelay: randomDelay,
            randomDelayRange: randomDelayRange,
            repeatCount: repeatCount,
            notificationPersistence: notificationPersistence,
            soundOnClick: soundOnClick ?? SoundCatalog.noSoundID,
            soundOnStart: soundOnStart ?? SoundCatalog.noSoundID,
            edgeLimits: edgeLimits
        )
    }

    private func allZonesEnabledLimits(threshold: Double = 5) -> EdgeLimits {
        EdgeLimits(
            isEnabled: true,
            threshold: threshold,
            topLeft: true, top: true, topRight: true,
            left: true, right: true,
            bottomLeft: true, bottom: true, bottomRight: true
        )
    }

    private func resumeTextInputYields(count: Int) async {
        for _ in 0..<count {
            await mockDelayer.waitAndResumeNextYield()
        }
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

    func testExecuteMacro_WhenExecutionBlocked_DoesNotStartOrCheckPermission() async {
        // Given
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let macro = createTestMacro()
        sut.setExecutionBlocked(true)
        mockPermissionService.reset()

        // When
        let executionTask = await sut.executeMacro(macro)

        // Then
        XCTAssertNil(executionTask)
        XCTAssertFalse(sut.isActive(macro))
        XCTAssertEqual(mockPermissionService.hasAccessibilityPermissionAsyncCallCount, 0)
        XCTAssertTrue(mockEventPoster.mouseDownEvents.isEmpty)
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

    func testExecuteMacro_DisabledMacro_DoesNotStartOrRequestPermission() async {
        // Given
        let sut = createService()
        let macro = createTestMacro(isEnabled: false)

        // When
        let executionTask = await sut.executeMacro(macro)

        // Then
        XCTAssertNil(executionTask)
        XCTAssertFalse(sut.isActive(macro))
        XCTAssertEqual(mockPermissionService.hasAccessibilityPermissionAsyncCallCount, 0)
        XCTAssertEqual(mockSoundService.playSoundCallCount, 0)
        XCTAssertEqual(mockEventPoster.mouseDownEvents.count, 0)
        XCTAssertEqual(mockNotificationService.showPopupCallCount, 1)
        XCTAssertEqual(
            mockNotificationService.lastShownNotification?.title,
            String(localized: "Can't Run \(macro.name)")
        )
    }

    func testExecuteMacro_UnconfiguredKeyPress_DoesNotPostKeyCodeZero() async {
        // Given
        let sut = createService()
        let action = KeyPressAction()
        let macro = createTestMacro(action: AnyMacroAction(action))

        // When
        let executionTask = await sut.executeMacro(macro)

        // Then
        XCTAssertNil(executionTask)
        XCTAssertFalse(macro.isValid)
        XCTAssertEqual(mockPermissionService.hasAccessibilityPermissionAsyncCallCount, 0)
        XCTAssertEqual(mockEventPoster.keyDownEvents.count, 0)
        XCTAssertEqual(mockEventPoster.keyUpEvents.count, 0)
        XCTAssertEqual(mockNotificationService.showPopupCallCount, 1)
        XCTAssertEqual(
            mockNotificationService.lastShownNotification?.subtitle,
            String(localized: "Finish configuring this macro before running it.")
        )
    }

    func testExecuteMacro_InvalidDelay_DoesNotStartOrSleep() async {
        // Given
        let sut = createService()
        let macro = createTestMacro(delay: 0)

        // When
        let executionTask = await sut.executeMacro(macro)

        // Then
        XCTAssertNil(executionTask)
        XCTAssertFalse(macro.isValid)
        XCTAssertFalse(sut.isActive(macro))
        XCTAssertEqual(mockPermissionService.hasAccessibilityPermissionAsyncCallCount, 0)
        XCTAssertEqual(mockSoundService.playSoundCallCount, 0)

        let sleepCount = await mockDelayer.sleepCalls.count
        XCTAssertEqual(sleepCount, 0)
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
    
    // MARK: - Emoji in notifications

    /// Emoji is carried in `metadata.emoji` so the popup view can render it in
    /// the icon slot. The title stays as the bare macro name to avoid the
    /// emoji appearing twice.
    func testNotification_StartAndStop_CarryEmojiInMetadata_WhenSet() async {
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let macro = createTestMacro(
            name: "Rocket Click",
            emoji: "🚀",
            notificationPersistence: .startAndEnd
        )

        let executionTask = await sut.executeMacro(macro)
        await mockDelayer.waitForSleeps(count: 1)

        XCTAssertEqual(
            mockNotificationService.lastShownNotification?.title,
            String(localized: "Started \(macro.name)")
        )
        XCTAssertEqual(mockNotificationService.lastShownNotification?.metadata?.emoji, "🚀")

        await mockDelayer.resumeNextSleep()
        await executionTask?.value
        XCTAssertEqual(
            mockNotificationService.lastShownNotification?.title,
            String(localized: "Stopped \(macro.name)")
        )
        XCTAssertEqual(mockNotificationService.lastShownNotification?.metadata?.emoji, "🚀")
    }

    func testNotification_OmitsEmojiMetadata_WhenUnset() async {
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let macro = createTestMacro(
            name: "Plain Click",
            emoji: "",
            notificationPersistence: .startAndEnd
        )

        let executionTask = await sut.executeMacro(macro)
        await mockDelayer.waitForSleeps(count: 1)

        XCTAssertEqual(
            mockNotificationService.lastShownNotification?.title,
            String(localized: "Started \(macro.name)")
        )
        XCTAssertNil(mockNotificationService.lastShownNotification?.metadata?.emoji)

        await mockDelayer.resumeNextSleep()
        await executionTask?.value
    }

    func testNotification_WhileRunning_CarriesEmojiInMetadata() async {
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let macro = createTestMacro(
            name: "Spam",
            emoji: "🍕",
            notificationPersistence: .whileRunning
        )

        let executionTask = await sut.executeMacro(macro)
        await mockDelayer.waitForSleeps(count: 1)

        XCTAssertEqual(mockNotificationService.lastShownNotification?.title, "Spam")
        XCTAssertEqual(mockNotificationService.lastShownNotification?.metadata?.emoji, "🍕")

        await mockDelayer.resumeNextSleep()
        await executionTask?.value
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
        mockRandomProvider.randomValues = [0, 6]
        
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
    
    // MARK: - Text Input Tests

    func testTextInput_PostsUnicodeStringPerCharacter() async {
        // Given
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let action = TextInputAction(text: "abc", perCharacterDelay: 0)
        let macro = createTestMacro(action: AnyMacroAction(action))

        // When
        let executionTask = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep()
        await resumeTextInputYields(count: 2)
        await executionTask?.value

        // Then — one unicode-string call per character, in order
        XCTAssertEqual(mockEventPoster.unicodeEvents.count, 3)
        XCTAssertEqual(mockEventPoster.unicodeEvents.map(\.string), ["a", "b", "c"])
    }

    func testTextInput_NewlineUsesReturnKeyCode() async {
        // Given — text with an embedded newline
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let action = TextInputAction(text: "a\nb", perCharacterDelay: 0)
        let macro = createTestMacro(action: AnyMacroAction(action))

        // When
        let executionTask = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep()
        await resumeTextInputYields(count: 2)
        await executionTask?.value

        // Then — "a" and "b" via unicode, newline via Return (keyCode 36)
        XCTAssertEqual(mockEventPoster.unicodeEvents.map(\.string), ["a", "b"])
        XCTAssertEqual(mockEventPoster.keyDownEvents.count, 1)
        XCTAssertEqual(mockEventPoster.keyDownEvents.first?.virtualKey, 36)
        XCTAssertEqual(mockEventPoster.keyUpEvents.count, 1)
        XCTAssertEqual(mockEventPoster.keyUpEvents.first?.virtualKey, 36)
    }

    func testTextInput_TabUsesTabKeyCode() async {
        // Given
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let action = TextInputAction(text: "\t", perCharacterDelay: 0)
        let macro = createTestMacro(action: AnyMacroAction(action))

        // When
        let executionTask = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep()
        await executionTask?.value

        // Then — Tab via key event (keyCode 48), no unicode
        XCTAssertEqual(mockEventPoster.unicodeEvents.count, 0)
        XCTAssertEqual(mockEventPoster.keyDownEvents.first?.virtualKey, 48)
    }

    func testTextInput_AlwaysIgnoresHeldModifiers() async {
        // Given — a system modifier is held (e.g. the user's trigger keybind is still pressed)
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        mockModifierMonitor.currentFlags = [.maskCommand, .maskShift]
        let sut = createService()
        let action = TextInputAction(text: "a", perCharacterDelay: 0)
        let macro = createTestMacro(action: AnyMacroAction(action))

        // When
        let executionTask = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep()
        await executionTask?.value

        // Then — flags are always zero. keyboardSetUnicodeString ignores them
        // anyway, but enforcing this also protects the Return/Tab paths where
        // flags ARE honored (a trailing ⌘+Return in the macro would otherwise
        // misfire in the target app).
        XCTAssertEqual(mockEventPoster.unicodeEvents.count, 1)
        XCTAssertEqual(mockEventPoster.unicodeEvents.first?.flags, [])
    }

    func testTextInput_PerCharacterDelay_SleepsBetweenChars() async {
        // Given — 3 chars, 10ms delay → 2 inter-char sleeps of 10ms each (no delay after last)
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let action = TextInputAction(text: "abc", perCharacterDelay: 0.010)
        let macro = createTestMacro(action: AnyMacroAction(action))

        // When
        let executionTask = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep() // initial macro delay
        await mockDelayer.waitAndResumeNextSleep() // after 'a'
        await mockDelayer.waitAndResumeNextSleep() // after 'b'
        await executionTask?.value

        // Then — sleeps[0] is the macro's initial 100ms delay; [1] and [2] are
        // the per-character 10ms gaps. No 4th sleep after the last char.
        let sleeps = await mockDelayer.sleepCalls
        XCTAssertEqual(sleeps.count, 3)
        XCTAssertEqual(sleeps[1], 10_000_000)
        XCTAssertEqual(sleeps[2], 10_000_000)
        XCTAssertEqual(mockEventPoster.unicodeEvents.count, 3)
    }

    func testTextInput_PlaysNoIterationSound_EvenWhenSoundOnClickIsSet() async {
        // Given — soundOnClick is set, but text input should never play it.
        // Only the start sound goes through SoundService for textInput macros.
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let action = TextInputAction(text: "abc", perCharacterDelay: 0)
        let macro = createTestMacro(
            action: AnyMacroAction(action),
            soundOnStart: "start.wav",
            soundOnClick: "type.wav"
        )

        // When
        let executionTask = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep()
        await resumeTextInputYields(count: 2)
        await executionTask?.value

        // Then — start.wav played once, type.wav never
        XCTAssertEqual(mockSoundService.soundNamesPlayed, ["start.wav"])
        XCTAssertEqual(mockEventPoster.unicodeEvents.count, 3)
    }

    func testTextInput_ZeroDelayYieldsBetweenCharactersSoStopAllCanCancel() async {
        // Given — a zero-delay text macro is parked at the first cooperative
        // yield after typing "a", leaving the MainActor free for Stop All.
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let action = TextInputAction(text: "abc", perCharacterDelay: 0)
        let macro = createTestMacro(action: AnyMacroAction(action))

        // When
        let executionTask = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep()
        await mockDelayer.waitForYields(count: 1)

        XCTAssertEqual(mockEventPoster.unicodeEvents.map(\.string), ["a"])

        sut.stopAllMacros()
        await mockDelayer.resumeNextYield()
        await executionTask?.value

        // Then — cancellation is observed before "b" or "c" can be posted.
        XCTAssertEqual(mockEventPoster.unicodeEvents.map(\.string), ["a"])
        XCTAssertFalse(sut.isActive(macro))
    }

    func testTextInput_EmptyText_PostsNothing() async {
        // Given — empty TextInputAction is invalid, so executeMacro should bail
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let action = TextInputAction(text: "")
        let macro = createTestMacro(action: AnyMacroAction(action))

        // When
        let executionTask = await sut.executeMacro(macro)

        // Then — invalid macro: never starts, no events
        XCTAssertNil(executionTask)
        XCTAssertEqual(mockEventPoster.unicodeEvents.count, 0)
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
        XCTAssertEqual(lastSleep, 120_000_000)
        await mockDelayer.resumeNextSleep()
        
        await executionTask?.value
        
        // Then
        let expectedSleepCalls: [UInt64] = [100_000_000, 120_000_000]
        let actualSleepCalls = await mockDelayer.sleepCalls
        XCTAssertEqual(actualSleepCalls, expectedSleepCalls)
    }

    // MARK: - Target-Time Scheduling Tests

    func testIterationOverhead_IsSubtractedFromNextSleep() async {
        // Given — 100ms period, iteration "takes" 30ms of mock-clock time.
        // Target-time scheduler should sleep 70ms, not 100ms.
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let macro = createTestMacro(delay: 100, repeatCount: 2)

        // Advance the mock clock by 30ms whenever the iteration's click sound
        // plays. (First playSound call is the start sound, which fires before
        // the loop reads `nextFireTime` — its advance is absorbed into the
        // baseline. Subsequent calls are inside the iteration body.)
        mockSoundService.onPlaySound = { [weak mockClock, weak mockSoundService] _ in
            guard let mockClock, let mockSoundService else { return }
            if mockSoundService.playSoundCallCount > 1 {
                mockClock.advance(byMilliseconds: 30)
            }
        }

        // When
        let executionTask = await sut.executeMacro(macro)

        // Initial delay (unchanged: pre-loop intentional wait)
        await mockDelayer.waitForSleeps(count: 1)
        let initial = await mockDelayer.sleepCalls[0]
        XCTAssertEqual(initial, 100_000_000)
        await mockDelayer.resumeNextSleep()

        // Loop residual: 100ms period − 30ms iteration overhead = 70ms
        await mockDelayer.waitForSleeps(count: 2)
        let residual = await mockDelayer.sleepCalls[1]
        XCTAssertEqual(residual, 70_000_000,
            "Scheduler should subtract iteration overhead from the target period.")

        await mockDelayer.resumeNextSleep()
        await executionTask?.value
    }

    func testIterationOverhead_GreaterThanPeriod_SleepsZero() async {
        // Given — 50ms period, iteration "takes" 200ms. Overhead > period,
        // so the scheduler should clamp the residual to 0 (no negative,
        // no burst catch-up).
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let macro = createTestMacro(delay: 50, repeatCount: 2)

        mockSoundService.onPlaySound = { [weak mockClock, weak mockSoundService] _ in
            guard let mockClock, let mockSoundService else { return }
            if mockSoundService.playSoundCallCount > 1 {
                mockClock.advance(byMilliseconds: 200)
            }
        }

        // When
        let executionTask = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep() // initial delay

        // Then — residual clamps to 0
        await mockDelayer.waitForSleeps(count: 2)
        let residual = await mockDelayer.sleepCalls[1]
        XCTAssertEqual(residual, 0,
            "When iteration overhead exceeds the period, sleep should be 0 — not negative, not a burst.")

        await mockDelayer.resumeNextSleep()
        await executionTask?.value
    }

    func testRandomDelay_RandomizesTargetPeriod_NotResidual() async {
        // Given — base 100ms, range 1.0...2.0 with mockRandom value 1.5
        // → multiplier = 1.5 → target period 150ms.
        // Iteration takes 20ms → residual should be 130ms.
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        mockRandomProvider.randomValues = [1.5]
        let sut = createService()
        let macro = createTestMacro(
            delay: 100,
            repeatCount: 2,
            randomDelay: true,
            randomDelayRange: 1.0...2.0
        )

        mockSoundService.onPlaySound = { [weak mockClock, weak mockSoundService] _ in
            guard let mockClock, let mockSoundService else { return }
            if mockSoundService.playSoundCallCount > 1 {
                mockClock.advance(byMilliseconds: 20)
            }
        }

        // When
        let executionTask = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep() // initial delay (no random)

        // Then — random multiplier scales the *period* (150ms), overhead (20ms)
        // is subtracted from that → residual = 130ms.
        await mockDelayer.waitForSleeps(count: 2)
        let residual = await mockDelayer.sleepCalls[1]
        XCTAssertEqual(residual, 130_000_000,
            "Random multiplier scales the target period; overhead subtracts from the scaled value.")

        await mockDelayer.resumeNextSleep()
        await executionTask?.value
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
        XCTAssertEqual(
            mockNotificationService.lastShownNotification?.title,
            String(localized: "Stopped \(macro.name)")
        )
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
        await executionTask?.value
        
        // Then
        XCTAssertFalse(sut.isActive(macro))
        XCTAssertEqual(mockEventPoster.mouseDownEvents.count, 1)
        
        let continuationsCount = await mockDelayer.continuations.count
        XCTAssertEqual(continuationsCount, 0)
    }
    
    // MARK: - Edge Limit Tests

    func testExecution_edgeLimitsDisabled_doesNotStop() async {
        // Given — limits disabled by default; cursor at corner shouldn't matter
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        mockMouseInfo.mouseLocation = CGPoint(x: 1, y: 899)
        mockScreenInfo.screenContainingResult = MockNSScreen(frame: NSRect(x: 0, y: 0, width: 1440, height: 900))

        let sut = createService()
        let macro = createTestMacro(delay: 10, repeatCount: 3)

        // When
        let executionTask = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep() // initial
        await mockDelayer.waitAndResumeNextSleep() // iter 1 → 2
        await mockDelayer.waitAndResumeNextSleep() // iter 2 → 3
        await executionTask?.value

        // Then
        XCTAssertEqual(mockEventPoster.mouseDownEvents.count, 3)
        XCTAssertFalse(sut.isActive(macro))
        // screen lookup should not have been called since limits were disabled
        XCTAssertEqual(mockScreenInfo.screenContainingCallCount, 0)
    }

    func testExecution_mouseAtCornerOnStart_zeroIterations() async {
        // Given — limits enabled, mouse already in top-left corner
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        mockMouseInfo.mouseLocation = CGPoint(x: 1, y: 899)
        mockScreenInfo.screenContainingResult = MockNSScreen(frame: NSRect(x: 0, y: 0, width: 1440, height: 900))

        let sut = createService()
        let macro = createTestMacro(
            delay: 10,
            repeatCount: 5,
            edgeLimits: allZonesEnabledLimits()
        )

        // When
        let executionTask = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep() // initial delay only
        await executionTask?.value

        // Then — no clicks emitted, macro stopped
        XCTAssertEqual(mockEventPoster.mouseDownEvents.count, 0)
        XCTAssertFalse(sut.isActive(macro))
        XCTAssertGreaterThan(mockScreenInfo.screenContainingCallCount, 0)
    }

    func testExecution_mouseMovesToEdgeMidRun_breaks() async {
        // Given — start at center, move to corner mid-run
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        mockMouseInfo.mouseLocation = CGPoint(x: 720, y: 450)
        mockScreenInfo.screenContainingResult = MockNSScreen(frame: NSRect(x: 0, y: 0, width: 1440, height: 900))

        let sut = createService()
        let macro = createTestMacro(
            delay: 10,
            repeatCount: 5,
            edgeLimits: allZonesEnabledLimits()
        )

        // When
        let executionTask = await sut.executeMacro(macro)

        // Initial delay — sleep 1
        await mockDelayer.waitForSleeps(count: 1)
        await mockDelayer.resumeNextSleep()

        // After iteration 1 click, sleep 2 (loop delay) is enqueued
        await mockDelayer.waitForSleeps(count: 2)
        XCTAssertEqual(mockEventPoster.mouseDownEvents.count, 1)
        await mockDelayer.resumeNextSleep()

        // After iteration 2 click, sleep 3 enqueued
        await mockDelayer.waitForSleeps(count: 3)
        XCTAssertEqual(mockEventPoster.mouseDownEvents.count, 2)

        // Move mouse to top-left corner before iteration 3
        mockMouseInfo.mouseLocation = CGPoint(x: 1, y: 899)
        await mockDelayer.resumeNextSleep()

        await executionTask?.value

        // Then — only 2 clicks, then edge-limit triggered
        XCTAssertEqual(mockEventPoster.mouseDownEvents.count, 2)
        XCTAssertFalse(sut.isActive(macro))
    }

    func testExecution_edgeLimitWithDisabledZoneAtCursor_doesNotStop() async {
        // Given — only `top` enabled, cursor in bottom-left corner
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        mockMouseInfo.mouseLocation = CGPoint(x: 1, y: 1)
        mockScreenInfo.screenContainingResult = MockNSScreen(frame: NSRect(x: 0, y: 0, width: 1440, height: 900))

        let limits = EdgeLimits(
            isEnabled: true,
            threshold: 5,
            topLeft: false, top: true, topRight: false,
            left: false, right: false,
            bottomLeft: false, bottom: false, bottomRight: false
        )

        let sut = createService()
        let macro = createTestMacro(delay: 10, repeatCount: 3, edgeLimits: limits)

        // When
        let executionTask = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep() // initial
        await mockDelayer.waitAndResumeNextSleep() // iter 1 → 2
        await mockDelayer.waitAndResumeNextSleep() // iter 2 → 3
        await executionTask?.value

        // Then — all 3 clicks emitted (cursor in BL but BL zone disabled)
        XCTAssertEqual(mockEventPoster.mouseDownEvents.count, 3)
    }

    func testExecution_multiScreen_usesContainingScreen() async {
        // Given — secondary monitor at (1440,0,1440,900); cursor near its left edge
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        mockMouseInfo.mouseLocation = CGPoint(x: 1442, y: 450)
        mockScreenInfo.screenContainingResult = MockNSScreen(frame: NSRect(x: 1440, y: 0, width: 1440, height: 900))

        let limits = EdgeLimits(
            isEnabled: true,
            threshold: 5,
            topLeft: false, top: false, topRight: false,
            left: true, right: false,
            bottomLeft: false, bottom: false, bottomRight: false
        )

        let sut = createService()
        let macro = createTestMacro(delay: 10, repeatCount: 5, edgeLimits: limits)

        // When
        let executionTask = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep()
        await executionTask?.value

        // Then — cursor at left edge of secondary (x=1442 vs frame.minX=1440 → 2 px in)
        XCTAssertEqual(mockEventPoster.mouseDownEvents.count, 0)
        XCTAssertFalse(sut.isActive(macro))
    }

    func testExecution_edgeLimitTriggers_dispatchesEdgeLimitNotification() async {
        // Given — cursor at corner, persistence=.none (edge-limit notification should still fire)
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        mockMouseInfo.mouseLocation = CGPoint(x: 1, y: 899)
        mockScreenInfo.screenContainingResult = MockNSScreen(frame: NSRect(x: 0, y: 0, width: 1440, height: 900))

        let sut = createService()
        let macro = createTestMacro(
            delay: 10,
            repeatCount: 5,
            notificationPersistence: .none,
            edgeLimits: allZonesEnabledLimits()
        )

        // When
        let executionTask = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep()
        await executionTask?.value

        // Then — exactly one notification (the edge-limit one) despite persistence=.none
        XCTAssertEqual(mockNotificationService.showPopupCallCount, 1)
        XCTAssertEqual(mockNotificationService.lastShownNotification?.style, .warning)
        XCTAssertEqual(
            mockNotificationService.lastShownNotification?.subtitle,
            String(localized: "Cursor reached zone: \(EdgeZone.topLeft.displayName)"),
            "Subtitle should announce the triggering zone and name the actual zone"
        )
    }

    func testExecution_edgeLimitNoScreen_doesNotStop() async {
        // Given — limits enabled but screen lookup returns nil (no screen contains cursor)
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        mockMouseInfo.mouseLocation = CGPoint(x: 1, y: 899)
        mockScreenInfo.screenContainingResult = nil

        let sut = createService()
        let macro = createTestMacro(
            delay: 10,
            repeatCount: 2,
            edgeLimits: allZonesEnabledLimits()
        )

        // When
        let executionTask = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep()
        await mockDelayer.waitAndResumeNextSleep()
        await executionTask?.value

        // Then — fail-open: without a screen frame to compare against, run normally
        XCTAssertEqual(mockEventPoster.mouseDownEvents.count, 2)
    }

    // MARK: - Key Sequence Tests

    func testKeySequence_PlaysOverlappingTimelineWithConfiguredOnlyModifiers() async {
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        mockModifierMonitor.currentFlags = [.maskCommand]
        let sut = createService()
        let sequence = SequenceAction(steps: [
            sequenceStep(key: "w", code: 13, modifiers: [.shift], start: 0, hold: 100),
            sequenceStep(key: "d", code: 2, modifiers: [], start: 50, hold: 100)
        ])
        let macro = createTestMacro(action: AnyMacroAction(sequence), delay: 10, repeatCount: 1)

        let task = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep() // deterministic initial delay
        await mockDelayer.waitForSleeps(count: 2) // W down, waiting for D down

        XCTAssertEqual(mockEventPoster.keyEventOrder.map(\.virtualKey), [13])
        XCTAssertEqual(mockEventPoster.keyEventOrder[0].flags, [.maskShift])

        await mockDelayer.resumeNextSleep()
        await mockDelayer.waitForSleeps(count: 3) // D down, waiting for W up
        XCTAssertEqual(mockEventPoster.keyEventOrder.map(\.virtualKey), [13, 2])
        XCTAssertEqual(mockEventPoster.keyEventOrder[1].flags, [])

        await mockDelayer.resumeNextSleep()
        await mockDelayer.waitForSleeps(count: 4) // W up, waiting for D up
        await mockDelayer.resumeNextSleep()
        await task?.value

        XCTAssertEqual(mockEventPoster.keyEventOrder.map(\.virtualKey), [13, 2, 13, 2])
        XCTAssertEqual(mockEventPoster.keyEventOrder.map(\.isDown), [true, true, false, false])
    }

    func testKeySequence_AtSameTimePostsKeyUpBeforeKeyDown() async {
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let sequence = SequenceAction(steps: [
            sequenceStep(key: "a", code: 0, start: 0, hold: 100),
            sequenceStep(key: "b", code: 11, start: 100, hold: 20)
        ])
        let macro = createTestMacro(action: AnyMacroAction(sequence), delay: 10, repeatCount: 1)

        let task = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep()
        await mockDelayer.waitAndResumeNextSleep()
        await mockDelayer.waitForSleeps(count: 3)

        XCTAssertEqual(mockEventPoster.keyEventOrder.map(\.virtualKey), [0, 0, 11])
        XCTAssertEqual(mockEventPoster.keyEventOrder.map(\.isDown), [true, false, true])

        await mockDelayer.resumeNextSleep()
        await task?.value
    }

    func testKeySequence_CancellationReleasesHeldKeysExactlyOnce() async {
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let sequence = SequenceAction(steps: [
            sequenceStep(key: "a", code: 0, modifiers: [.option], start: 0, hold: 500)
        ])
        let macro = createTestMacro(action: AnyMacroAction(sequence), delay: 10, repeatCount: 1)

        let task = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep()
        await mockDelayer.waitForSleeps(count: 2)
        XCTAssertEqual(mockEventPoster.keyDownEvents.count, 1)

        sut.stopMacro(macro)
        await mockDelayer.resumeNextSleep()
        await task?.value

        XCTAssertEqual(mockEventPoster.keyUpEvents.count, 1)
        XCTAssertEqual(mockEventPoster.keyUpEvents[0].virtualKey, 0)
        XCTAssertEqual(mockEventPoster.keyUpEvents[0].flags, [.maskAlternate])
    }

    func testKeySequence_CancellationReleasesMultipleKeysInReversePressOrder() async {
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let sequence = SequenceAction(steps: [
            sequenceStep(key: "a", code: 0, start: 0, hold: 500),
            sequenceStep(key: "b", code: 11, start: 10, hold: 500)
        ])
        let macro = createTestMacro(action: AnyMacroAction(sequence), delay: 10, repeatCount: 1)

        let task = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep()
        await mockDelayer.waitAndResumeNextSleep()
        await mockDelayer.waitForSleeps(count: 3)
        XCTAssertEqual(mockEventPoster.keyDownEvents.map(\.virtualKey), [0, 11])

        sut.stopMacro(macro)
        await mockDelayer.resumeNextSleep()
        await task?.value

        XCTAssertEqual(mockEventPoster.keyUpEvents.map(\.virtualKey), [11, 0])
    }

    func testKeySequence_SleepFailureReleasesHeldKeysAndStopsRepeating() async {
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let sequence = SequenceAction(steps: [
            sequenceStep(key: "a", code: 0, start: 0, hold: 500)
        ])
        let macro = createTestMacro(action: AnyMacroAction(sequence), delay: 10, repeatCount: -1)

        let task = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep()
        await mockDelayer.waitForSleeps(count: 2)
        await mockDelayer.failNextSleep()
        await task?.value

        XCTAssertEqual(mockEventPoster.keyDownEvents.map(\.virtualKey), [0])
        XCTAssertEqual(mockEventPoster.keyUpEvents.map(\.virtualKey), [0])
        XCTAssertFalse(sut.isActive(macro))
    }

    func testKeySequence_RepeatsWholeSequenceAfterRepeatPause() async {
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        let sut = createService()
        let sequence = SequenceAction(
            steps: [sequenceStep(key: "a", code: 0, start: 0, hold: 10)],
            repeatPauseMilliseconds: 25
        )
        let macro = createTestMacro(action: AnyMacroAction(sequence), delay: 7, repeatCount: 2)

        let task = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep() // initial 7 ms
        await mockDelayer.waitAndResumeNextSleep() // first hold 10 ms
        await mockDelayer.waitAndResumeNextSleep() // repeat pause 25 ms
        await mockDelayer.waitAndResumeNextSleep() // second hold 10 ms
        await task?.value

        let sleeps = await mockDelayer.sleepCalls
        XCTAssertEqual(sleeps, [7_000_000, 10_000_000, 25_000_000, 10_000_000])
        XCTAssertEqual(mockEventPoster.keyDownEvents.count, 2)
        XCTAssertEqual(mockEventPoster.keyUpEvents.count, 2)
    }

    func testKeySequence_RandomizesEveryPositiveTimelineIntervalNotInitialDelay() async {
        mockPermissionService.hasAccessibilityPermissionSubject.send(true)
        mockRandomProvider.randomValues = [1.5]
        let sut = createService()
        let sequence = SequenceAction(steps: [
            sequenceStep(key: "a", code: 0, start: 20, hold: 30)
        ])
        let macro = createTestMacro(
            action: AnyMacroAction(sequence),
            delay: 10,
            repeatCount: 1,
            randomDelay: true,
            randomDelayRange: 1.0...2.0
        )

        let task = await sut.executeMacro(macro)
        await mockDelayer.waitAndResumeNextSleep()
        await mockDelayer.waitAndResumeNextSleep()
        await mockDelayer.waitAndResumeNextSleep()
        await task?.value

        let sleeps = await mockDelayer.sleepCalls
        XCTAssertEqual(sleeps, [10_000_000, 30_000_000, 45_000_000])
    }

    func testExecutionBlockTokensComposeWithManualBlocking() {
        let sut = createService()
        sut.setExecutionBlocked(true)
        let token = sut.acquireExecutionBlock()
        sut.setExecutionBlocked(false)
        XCTAssertTrue(sut.isExecutionBlocked)

        sut.releaseExecutionBlock(token)
        XCTAssertFalse(sut.isExecutionBlocked)
    }

    private func sequenceStep(
        key: String,
        code: UInt16,
        modifiers: NSEvent.ModifierFlags = [],
        start: Double,
        hold: Double
    ) -> SequenceStep {
        SequenceStep(
            startOffsetMilliseconds: start,
            holdDurationMilliseconds: hold,
            payload: .keyChord(KeyShortcut(key: key, modifiers: modifiers, keyCode: code))
        )
    }

    // MARK: - Helper Methods

    private func resetMocks() async {
        mockNotificationService.reset()
        mockSoundService.reset()
        mockPermissionService.reset()
        mockEventPoster.reset()
        await mockDelayer.reset()
        mockScreenInfo.reset()
        mockMouseInfo.reset()
        mockRandomProvider.reset()
        mockModifierMonitor.reset()
        mockClock.reset()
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
            randomNumberProvider: mockRandomProvider,
            clock: mockClock
        )
    }
}
