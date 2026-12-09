//
//  MacroEditorViewModelTests.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/7/25.
//

@testable import KeyAutoClicker
import XCTest
import Combine

@MainActor
final class MacroEditorViewModelTests: XCTestCase {
    
    // MARK: - Properties
    
    var sut: MacroEditorViewModel!
    var mockSoundService: MockSoundService!
    var mockNotificationService: MockNotificationService!
    var mockEdgeLimitsPreview: MockEdgeLimitsPreview!
    var mockSequenceRecorder: MockKeySequenceRecorderService!
    var mockExecutorService: MockMacroExecutorService!
    var testMacro: Macro!
    var cancellables: Set<AnyCancellable>!
    
    // MARK: - Setup/Teardown
    
    override func setUp() async throws {
        try await super.setUp()
        
        mockSoundService = MockSoundService()
        mockNotificationService = MockNotificationService()
        mockEdgeLimitsPreview = MockEdgeLimitsPreview()
        mockSequenceRecorder = MockKeySequenceRecorderService()
        mockExecutorService = MockMacroExecutorService()
        testMacro = Macro(name: "Test Macro", action: AnyMacroAction(MouseClickAction()))
        cancellables = Set<AnyCancellable>()
    }
    
    override func tearDown() async throws {
        sut = nil
        mockSoundService = nil
        mockNotificationService = nil
        mockEdgeLimitsPreview = nil
        mockSequenceRecorder = nil
        mockExecutorService = nil
        testMacro = nil
        cancellables = nil
        try await super.tearDown()
    }

    // Helper to create a fresh SUT
    private func createSUT(macro: Macro, isNew: Bool, onComplete: @escaping (Macro) -> Void = { _ in }) {
        sut = MacroEditorViewModel(
            macro: macro,
            isNew: isNew,
            onComplete: onComplete,
            soundService: mockSoundService,
            notificationService: mockNotificationService,
            keySequenceRecorderService: mockSequenceRecorder,
            executorService: mockExecutorService,
            edgeLimitsPreview: mockEdgeLimitsPreview
        )
    }
    
    // MARK: - Initialization Tests
    
    func testInitialization_SetsCorrectInitialValues() {
        // Given
        createSUT(macro: testMacro, isNew: true)
        
        // Then
        XCTAssertEqual(sut.macro.name, "Test Macro")
        XCTAssertTrue(sut.isNew)
        XCTAssertEqual(sut.delayInput, "100")
        XCTAssertEqual(sut.cpsInput, "10.00")
        XCTAssertFalse(sut.isEditingTiming)
    }
    
    func testInitialization_WithExistingMacro_SetsCorrectValues() {
        // Given
        var existingMacro = testMacro!
        existingMacro.delay = 500
        
        // When
        createSUT(macro: existingMacro, isNew: false)
        
        // Then
        XCTAssertFalse(sut.isNew)
        XCTAssertEqual(sut.delayInput, "500")
        XCTAssertEqual(sut.cpsInput, "2.00")
    }
    
    // MARK: - Key Shortcut Tests
    
    func testUpdateKeyShortcut_UpdatesMacroShortcut() {
        // Given
        createSUT(macro: testMacro, isNew: true)
        let shortcut = KeyShortcut(key: "A", modifiers: [], keyCode: 0)
        
        // When
        sut.updateKeyShortcut(shortcut)
        
        // Then
        XCTAssertEqual(sut.macro.keyShortcut.key, "A")
    }
    
    func testUpdateKeyShortcut_WithNil_SetsNeverShortcut() {
        // Given
        createSUT(macro: testMacro, isNew: true)
        
        // When
        sut.updateKeyShortcut(nil)
        
        // Then
        XCTAssertTrue(sut.macro.keyShortcut.isNever)
    }
    
    func testUpdateKeyShortcut_CallsUpdateHandler() {
        // Given
        var handlerCalled = false
        var receivedShortcut: KeyShortcut?
        
        let localSUT = MacroEditorViewModel(
            macro: testMacro,
            isNew: true,
            soundService: mockSoundService,
            notificationService: mockNotificationService,
            keySequenceRecorderService: mockSequenceRecorder,
            executorService: mockExecutorService,
            shortcutsUpdateHandler: { wrapper in
                handlerCalled = true
                receivedShortcut = wrapper
            }
        )
        
        let shortcut = KeyShortcut(key: "B", modifiers: [], keyCode: 1)
        
        // When
        localSUT.updateKeyShortcut(shortcut)
        
        // Then
        XCTAssertTrue(handlerCalled)
        XCTAssertNotNil(receivedShortcut)
        XCTAssertEqual(receivedShortcut?.key, "B")
    }
    
    // MARK: - Sound Tests
    
    func testTestSound_CallsSoundService() async {
        // Given
        createSUT(macro: testMacro, isNew: true)
        
        // When
        await sut.testSound("Ping")
        
        // Then
        XCTAssertEqual(mockSoundService.playSoundCallCount, 1)
    }
    
    func testPlayStartSound_PlaysCorrectSound() async {
        // Given
        createSUT(macro: testMacro, isNew: true)
        sut.macro.soundOnStart = "Glass"
        
        // When
        await sut.playStartSound()
        
        // Then
        XCTAssertEqual(mockSoundService.playSoundCallCount, 1)
    }
    
    func testPlayClickSound_PlaysCorrectSound() async {
        // Given
        createSUT(macro: testMacro, isNew: true)
        sut.macro.soundOnClick = "Basso"
        
        // When
        await sut.playClickSound()
        
        // Then
        XCTAssertEqual(mockSoundService.playSoundCallCount, 1)
    }
    
    func testOnSoundChanged_TestsSound() async {
        // Given
        createSUT(macro: testMacro, isNew: true)
        
        // When
        await sut.onSoundChanged("Pop")
        
        // Then
        XCTAssertEqual(mockSoundService.playSoundCallCount, 1)
    }
    
    // MARK: - Delay/CPS Tests
    
    func testUpdateDelay_UpdatesMacroDelay() {
        // Given
        createSUT(macro: testMacro, isNew: true)
        
        // When
        sut.updateDelay("2000")
        
        // Then
        XCTAssertEqual(sut.macro.delay, 2000)
        XCTAssertEqual(sut.delayInput, "2000")
        XCTAssertEqual(sut.cpsInput, "0.50")
        XCTAssertTrue(sut.isEditingTiming)
    }
    
    func testUpdateCPS_UpdatesMacroDelay() {
        // Given
        createSUT(macro: testMacro, isNew: true)
        
        // When
        sut.updateCPS("5")
        
        // Then
        XCTAssertEqual(sut.macro.delay, 200)
        XCTAssertEqual(sut.delayInput, "200")
        XCTAssertEqual(sut.cpsInput, "5")
        XCTAssertTrue(sut.isEditingTiming)
    }
    
    func testUpdateCPS_WithZero_DoesNotCrash() {
        // Given
        createSUT(macro: testMacro, isNew: true)
        
        // When
        sut.updateCPS("0")
        
        // Then
        XCTAssertEqual(sut.macro.delay, 100) // Original value
    }
    
    func testFinishTimingEdit_ClampsValuesToValidRange() {
        // Given
        createSUT(macro: testMacro, isNew: true)
        
        // When (Test upper limit)
        sut.updateDelay("10") // 100 CPS - should clamp to 30
        sut.finishTimingEdit()
        
        // Then
        XCTAssertEqual(sut.cpsInput, "30.00")
        XCTAssertFalse(sut.isEditingTiming)
        
        // When (Test lower limit)
        sut.updateDelay("100000000") // Very low CPS
        sut.finishTimingEdit()
        
        // Then
        let cps = 1000.0 / sut.macro.delay
        XCTAssertGreaterThanOrEqual(cps, 0.00001)
    }
    
    // MARK: - Repeat Count Tests
    
    func testToggleIndefiniteRepeat_ToIndefinite() {
        // Given
        createSUT(macro: testMacro, isNew: true)
        sut.macro.repeatCount = 5
        
        // When
        sut.toggleIndefiniteRepeat(true)
        
        // Then
        XCTAssertEqual(sut.macro.repeatCount, -1)
    }
    
    func testToggleIndefiniteRepeat_ToFinite() {
        // Given
        createSUT(macro: testMacro, isNew: true)
        sut.macro.repeatCount = -1
        
        // When
        sut.toggleIndefiniteRepeat(false)
        
        // Then
        XCTAssertEqual(sut.macro.repeatCount, 1)
    }
    
    // MARK: - Save Tests
    
    func testSave_CallsOnComplete() async {
        // Given
        var completeCalled = false
        var receivedMacro: Macro?
        
        // Use the SUT helper, but this time pass in a closure
        createSUT(macro: testMacro, isNew: true) { macro in
            completeCalled = true
            receivedMacro = macro
        }
        
        sut.macro.name = "Modified"
        
        // When
        await sut.save()
        
        // Then
        XCTAssertTrue(completeCalled)
        XCTAssertEqual(receivedMacro?.name, "Modified")
    }

    func testSave_FinishesInvalidTimingBeforeCompletion() async {
        // Given
        var receivedMacro: Macro?
        createSUT(macro: testMacro, isNew: true) { macro in
            receivedMacro = macro
        }
        sut.updateDelay("-5")

        // When
        await sut.save()

        // Then
        XCTAssertEqual(receivedMacro?.delay, 1000.0 / 30.0)
        XCTAssertEqual(sut.cpsInput, "30.00")
        XCTAssertFalse(sut.isEditingTiming)
        XCTAssertTrue(receivedMacro?.isValid ?? false)
    }
    
    // MARK: - Mouse Click Action Tests
    

    func testUpdateMouseRandomMovement_UpdatesAction() {
        // Given
        createSUT(macro: testMacro, isNew: true)
        
        // When
        sut.updateMouseRandomMovement(true)
        
        // Then
        XCTAssertTrue(sut.mouseClickAction?.moveMouse ?? false)
    }
    
    func testUpdateMouseMoveRange_UpdatesAction() {
        // Given
        createSUT(macro: testMacro, isNew: true)
        
        // When
        sut.updateMouseMoveRange(10)
        
        // Then
        XCTAssertEqual(sut.mouseClickAction?.moveRange, -10...10)
    }
    
    func testUpdateMouseFlipY_UpdatesAction() {
        // Given
        createSUT(macro: testMacro, isNew: true)
        
        // When
        sut.updateMouseFlipY(true)
        
        // Then
        XCTAssertTrue(sut.mouseClickAction?.flipY ?? false)
    }
    
    // MARK: - Key Press Action Tests
    
    func testKeyPressAction_ReturnsNilForMouseClickMacro() {
        // Given
        createSUT(macro: testMacro, isNew: true)
        
        // Then
        XCTAssertNil(sut.keyPressAction)
    }
    
    func testUpdateKeyPressKey_UpdatesAction() {
        // Given
        let keyPressMacro = Macro(name: "Key Press", action: AnyMacroAction(KeyPressAction()))
        createSUT(macro: keyPressMacro, isNew: true)
        
        let shortcut = KeyShortcut(key: "Space", modifiers: [], keyCode: 49)
        
        // When
        sut.updateKeyPressKey(shortcut)
        
        // Then
        XCTAssertEqual(sut.keyPressAction?.simulatedKey.key, "Space")
    }
    

    // MARK: - Binding Tests
    
    func testDelayInputBinding_Get() {
        // Given
        createSUT(macro: testMacro, isNew: true)
        
        // Then
        let binding = sut.delayInputBinding
        XCTAssertEqual(binding.wrappedValue, "100")
    }
    
    func testDelayInputBinding_Set() {
        // Given
        createSUT(macro: testMacro, isNew: true)
        let binding = sut.delayInputBinding
        
        // When
        binding.wrappedValue = "500"
        
        // Then
        XCTAssertEqual(sut.macro.delay, 500)
        XCTAssertTrue(sut.isEditingTiming)
    }
    
    func testCPSInputBinding_Get() {
        // Given
        createSUT(macro: testMacro, isNew: true)
        
        // Then
        let binding = sut.cpsInputBinding
        XCTAssertEqual(binding.wrappedValue, "10.00")
    }
    
    func testCPSInputBinding_Set() {
        // Given
        createSUT(macro: testMacro, isNew: true)
        let binding = sut.cpsInputBinding
        
        // When
        binding.wrappedValue = "10"
        
        // Then
        XCTAssertEqual(sut.macro.delay, 100)
        XCTAssertTrue(sut.isEditingTiming)
    }
    
    func testKeyShortcutBinding() {
        // Given
        createSUT(macro: testMacro, isNew: true)
        let binding = sut.keyShortcutBinding
        let shortcut = KeyShortcut(key: "F", modifiers: [], keyCode: 3)
        
        // When
        binding.wrappedValue = shortcut
        
        // Then
        XCTAssertEqual(sut.macro.keyShortcut.key, "F")
    }
    
    func testIndefiniteRepeatBinding() {
        // Given
        createSUT(macro: testMacro, isNew: true)
        let binding = sut.indefiniteRepeatBinding
        
        // Then
        XCTAssertFalse(binding.wrappedValue)
        
        // When
        binding.wrappedValue = true
        
        // Then
        XCTAssertEqual(sut.macro.repeatCount, -1)
        
        // When
        binding.wrappedValue = false
        
        // Then
        XCTAssertEqual(sut.macro.repeatCount, 1)
    }
    
    // MARK: - Computed Properties Tests
    
    func testNotificationDescription_None() {
        // Given
        createSUT(macro: testMacro, isNew: true)
        
        // When
        sut.macro.notificationPersistence = .none
        
        // Then
        XCTAssertEqual(sut.notificationDescription, String(localized: "No popups will be shown"))
    }
    
    func testNotificationDescription_StartAndEnd() {
        // Given
        createSUT(macro: testMacro, isNew: true)
        
        // When
        sut.macro.notificationPersistence = .startAndEnd
        
        // Then
        XCTAssertEqual(sut.notificationDescription, String(localized: "Will show a popup when the macro starts and stops"))
    }
    
    func testNotificationDescription_WhileRunning() {
        // Given
        createSUT(macro: testMacro, isNew: true)
        
        // When
        sut.macro.notificationPersistence = .whileRunning
        
        // Then
        XCTAssertEqual(sut.notificationDescription, String(localized: "Will show a popup the entire time the macro is running"))
    }
    
    func testAvailableSounds_ReturnsServiceSounds() {
        // Given
        createSUT(macro: testMacro, isNew: true)

        // Then
        XCTAssertEqual(sut.availableSounds, mockSoundService.availableSounds)
    }

    // MARK: - Edge Limit Tests

    func testInitialization_edgeLimitsDefault_areDisabled() {
        // Given
        createSUT(macro: testMacro, isNew: true)

        // Then
        XCTAssertFalse(sut.macro.edgeLimits.isEnabled)
        XCTAssertEqual(sut.macro.edgeLimits.threshold, 5.0)
        XCTAssertTrue(sut.macro.edgeLimits.topLeft)
        XCTAssertTrue(sut.macro.edgeLimits.bottomRight)
    }

    func testEdgeLimitsEnabledBinding_set_updatesMacro() {
        // Given
        createSUT(macro: testMacro, isNew: true)
        let binding = sut.edgeLimitsEnabledBinding
        XCTAssertFalse(binding.wrappedValue)

        // When
        binding.wrappedValue = true

        // Then
        XCTAssertTrue(sut.macro.edgeLimits.isEnabled)

        // And toggling back
        binding.wrappedValue = false
        XCTAssertFalse(sut.macro.edgeLimits.isEnabled)
    }

    func testUpdateEdgeThreshold_clampsToMin() {
        // Given
        createSUT(macro: testMacro, isNew: true)

        // When
        sut.updateEdgeThreshold(0)

        // Then
        XCTAssertEqual(sut.macro.edgeLimits.threshold, EdgeLimitBounds.minThreshold)
    }

    func testUpdateEdgeThreshold_clampsToMax() {
        // Given
        createSUT(macro: testMacro, isNew: true)

        // When
        sut.updateEdgeThreshold(1000)

        // Then
        XCTAssertEqual(sut.macro.edgeLimits.threshold, EdgeLimitBounds.maxThreshold)
    }

    func testUpdateEdgeThreshold_inRange_setsExactValue() {
        // Given
        createSUT(macro: testMacro, isNew: true)

        // When
        sut.updateEdgeThreshold(42)

        // Then
        XCTAssertEqual(sut.macro.edgeLimits.threshold, 42)
    }

    func testToggleEdgeZone_updatesMacro() {
        // Given
        createSUT(macro: testMacro, isNew: true)

        // When (toggle each zone off then verify)
        for zone in EdgeZone.allCases {
            sut.toggleEdgeZone(zone, enabled: false)
            XCTAssertFalse(sut.isEdgeZoneEnabled(zone), "Zone \(zone) should be disabled")
            XCTAssertFalse(sut.macro.edgeLimits.isZoneEnabled(zone))
        }

        // When (toggle each zone on)
        for zone in EdgeZone.allCases {
            sut.toggleEdgeZone(zone, enabled: true)
            XCTAssertTrue(sut.isEdgeZoneEnabled(zone))
            XCTAssertTrue(sut.macro.edgeLimits.isZoneEnabled(zone))
        }
    }

    func testInitialization_doesNotShowPreview() {
        // Given/When — creating the SUT initializes Combine bindings
        createSUT(macro: testMacro, isNew: true)

        // Then — initial publish is dropped, no preview shown
        XCTAssertEqual(mockEdgeLimitsPreview.showCallCount, 0)
    }

    func testToggleEdgeZone_triggersPreviewShow() {
        // Given
        createSUT(macro: testMacro, isNew: true)
        XCTAssertEqual(mockEdgeLimitsPreview.showCallCount, 0)

        // When
        sut.toggleEdgeZone(.topLeft, enabled: false)

        // Then
        XCTAssertEqual(mockEdgeLimitsPreview.showCallCount, 1)
        XCTAssertEqual(mockEdgeLimitsPreview.lastShownLimits?.topLeft, false)
    }

    func testUpdateEdgeThreshold_triggersPreviewShow() {
        // Given
        createSUT(macro: testMacro, isNew: true)

        // When
        sut.updateEdgeThreshold(20)

        // Then
        XCTAssertEqual(mockEdgeLimitsPreview.showCallCount, 1)
        XCTAssertEqual(mockEdgeLimitsPreview.lastShownLimits?.threshold, 20)
    }

    func testEnableEdgeLimits_triggersPreviewShow() {
        // Given
        createSUT(macro: testMacro, isNew: true)

        // When
        sut.edgeLimitsEnabledBinding.wrappedValue = true

        // Then
        XCTAssertEqual(mockEdgeLimitsPreview.showCallCount, 1)
        XCTAssertEqual(mockEdgeLimitsPreview.lastShownLimits?.isEnabled, true)
    }

    func testNonEdgeLimitChanges_doNotTriggerPreview() {
        // Given
        createSUT(macro: testMacro, isNew: true)

        // When — change unrelated fields
        sut.macro.name = "Renamed"
        sut.updateDelay("250")
        sut.toggleIndefiniteRepeat(true)

        // Then — preview never shown
        XCTAssertEqual(mockEdgeLimitsPreview.showCallCount, 0)
    }

    func testRedundantEdgeLimitsAssignment_doesNotTriggerPreview() {
        // Given
        createSUT(macro: testMacro, isNew: true)

        // When — set zone to its existing value
        let alreadyEnabled = sut.macro.edgeLimits.topLeft
        sut.toggleEdgeZone(.topLeft, enabled: alreadyEnabled)

        // Then — removeDuplicates() suppresses no-op edits
        XCTAssertEqual(mockEdgeLimitsPreview.showCallCount, 0)
    }

    func testIsEdgeZoneEnabled_reflectsMacroState() {
        // Given
        var macro = testMacro!
        macro.edgeLimits = EdgeLimits(
            isEnabled: true,
            threshold: 5,
            topLeft: false, top: true, topRight: false,
            left: true, right: false,
            bottomLeft: true, bottom: false, bottomRight: true
        )
        createSUT(macro: macro, isNew: false)

        // Then
        XCTAssertFalse(sut.isEdgeZoneEnabled(.topLeft))
        XCTAssertTrue(sut.isEdgeZoneEnabled(.top))
        XCTAssertFalse(sut.isEdgeZoneEnabled(.topRight))
        XCTAssertTrue(sut.isEdgeZoneEnabled(.left))
        XCTAssertFalse(sut.isEdgeZoneEnabled(.right))
        XCTAssertTrue(sut.isEdgeZoneEnabled(.bottomLeft))
        XCTAssertFalse(sut.isEdgeZoneEnabled(.bottom))
        XCTAssertTrue(sut.isEdgeZoneEnabled(.bottomRight))
    }

    // MARK: - Key Sequence Tests

    func testSequenceRecordingAppendsAndReleasesExecutionBlock() {
        let existing = sequenceStep(key: "a", code: 0, start: 0, hold: 50)
        let capturedW = sequenceStep(key: "w", code: 13, start: 0, hold: 100)
        let capturedD = sequenceStep(key: "d", code: 2, start: 25, hold: 40)
        let macro = Macro(
            name: "Sequence",
            action: AnyMacroAction(SequenceAction(steps: [existing]))
        )
        mockSequenceRecorder.stopResult = [capturedW, capturedD]
        createSUT(macro: macro, isNew: true)

        sut.startSequenceRecording()
        XCTAssertTrue(mockExecutorService.isExecutionBlocked)
        sut.stopSequenceRecording()

        let steps = sut.sequenceAction?.chronologicallyOrderedSteps
        XCTAssertEqual(steps?.count, 3)
        XCTAssertEqual(steps?[1].startOffsetMilliseconds, 150)
        XCTAssertEqual(steps?[2].startOffsetMilliseconds, 175)
        XCTAssertFalse(mockExecutorService.isExecutionBlocked)
    }

    func testAddSequenceKeyUsesSafeManualDefaults() async {
        let macro = Macro(name: "Sequence", action: AnyMacroAction(SequenceAction()))
        createSUT(macro: macro, isNew: true)
        let captured = sequenceStep(key: "k", code: 40, start: 0, hold: 275)

        sut.addSequenceKey()
        mockSequenceRecorder.completeSingleCapture(with: captured)
        await Task.yield()

        XCTAssertEqual(sut.sequenceAction?.steps.count, 1)
        XCTAssertEqual(sut.sequenceAction?.steps[0].startOffsetMilliseconds, 0)
        XCTAssertEqual(
            sut.sequenceAction?.steps[0].holdDurationMilliseconds,
            SequenceAction.defaultHoldDurationMilliseconds
        )
        XCTAssertFalse(mockExecutorService.isExecutionBlocked)
    }

    func testReplaceSequenceKeyPreservesTiming() async {
        let original = sequenceStep(key: "a", code: 0, start: 125, hold: 350)
        let macro = Macro(
            name: "Sequence",
            action: AnyMacroAction(SequenceAction(steps: [original]))
        )
        createSUT(macro: macro, isNew: true)

        sut.replaceSequenceKey(stepID: original.id)
        mockSequenceRecorder.completeSingleCapture(
            with: sequenceStep(key: "z", code: 6, start: 0, hold: 5)
        )
        await Task.yield()

        let replaced = sut.sequenceAction?.steps[0]
        XCTAssertEqual(replaced?.id, original.id)
        XCTAssertEqual(replaced?.shortcut?.keyCode, 6)
        XCTAssertEqual(replaced?.startOffsetMilliseconds, 125)
        XCTAssertEqual(replaced?.holdDurationMilliseconds, 350)
    }

    func testSequenceReorderPreservesChronologicalTimeSlots() {
        let first = sequenceStep(key: "a", code: 0, start: 0, hold: 20)
        let second = sequenceStep(key: "b", code: 11, start: 100, hold: 30)
        let third = sequenceStep(key: "c", code: 8, start: 200, hold: 40)
        let macro = Macro(
            name: "Sequence",
            action: AnyMacroAction(SequenceAction(steps: [first, second, third]))
        )
        createSUT(macro: macro, isNew: true)

        sut.moveSequenceStep(first.id, before: second.id)

        let ordered = sut.orderedSequenceSteps
        XCTAssertEqual(ordered.map { $0.shortcut?.key }, ["b", "a", "c"])
        XCTAssertEqual(ordered.map(\.startOffsetMilliseconds), [0, 100, 200])
    }

    func testSequencePreviewUsesTemporarySingleRunWithoutSoundsOrNotifications() async {
        var macro = Macro(
            name: "Sequence",
            action: AnyMacroAction(SequenceAction(steps: [
                sequenceStep(key: "a", code: 0, start: 0, hold: 50)
            ]))
        )
        macro.repeatCount = -1
        macro.soundOnStart = "Ping"
        macro.soundOnClick = "Pop"
        macro.notificationPersistence = .whileRunning
        createSUT(macro: macro, isNew: true)

        await sut.toggleSequencePreview()

        let preview = mockExecutorService.lastExecutedMacro
        XCTAssertNotEqual(preview?.id, macro.id)
        XCTAssertEqual(preview?.repeatCount, 1)
        XCTAssertEqual(preview?.notificationPersistence, NotificationPersistence.none)
        XCTAssertEqual(preview?.soundOnStart, SoundCatalog.noSoundID)
        XCTAssertEqual(preview?.soundOnClick, SoundCatalog.noSoundID)
    }

    func testSequenceCleanupCancelsCaptureAndReleasesOnlyItsToken() {
        let macro = Macro(name: "Sequence", action: AnyMacroAction(SequenceAction()))
        createSUT(macro: macro, isNew: true)
        mockExecutorService.setExecutionBlocked(true)
        sut.startSequenceRecording()
        mockExecutorService.setExecutionBlocked(false)
        XCTAssertTrue(mockExecutorService.isExecutionBlocked)

        sut.cleanupSequenceSession()

        XCTAssertEqual(mockSequenceRecorder.cancelCallCount, 1)
        XCTAssertFalse(mockExecutorService.isExecutionBlocked)
    }

    private func sequenceStep(
        key: String,
        code: UInt16,
        start: Double,
        hold: Double
    ) -> SequenceStep {
        SequenceStep(
            startOffsetMilliseconds: start,
            holdDurationMilliseconds: hold,
            payload: .keyChord(KeyShortcut(key: key, modifiers: [], keyCode: code))
        )
    }
}

// MARK: - Mock

@MainActor
final class MockEdgeLimitsPreview: EdgeLimitsPreviewing {
    var showCallCount = 0
    var hideCallCount = 0
    var lastShownLimits: EdgeLimits?

    func show(limits: EdgeLimits) {
        showCallCount += 1
        lastShownLimits = limits
    }

    func hide() {
        hideCallCount += 1
    }
}
