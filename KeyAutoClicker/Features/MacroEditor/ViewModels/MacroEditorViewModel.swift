//
//  MacroEditorViewModel.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/20/25.
//

import Combine
import SwiftUI

@MainActor
final class MacroEditorViewModel: ObservableObject {
    
    // MARK: - Published Properties
    
    @Published var macro: Macro
    @Published var delayInput: String = ""
    @Published var cpsInput: String = ""
    @Published var isEditingTiming: Bool = false
    @Published var timingLastEdited: Date = Date()
    @Published private(set) var sequenceRecorderMode: KeySequenceRecorderMode = .idle
    @Published private(set) var recordedSequenceSteps: [SequenceStep] = []
    @Published private(set) var isPreviewingSequence = false
    
    // MARK: - Properties
    
    let isNew: Bool
    let onComplete: ((Macro) async -> Void)?
    
    // MARK: - Services

    private let soundService: SoundServiceProtocol
    private let notificationService: NotificationServiceProtocol
    private let edgeLimitsPreview: EdgeLimitsPreviewing
    private let keySequenceRecorderService: KeySequenceRecorderServiceProtocol
    private let executorService: MacroExecutorServiceProtocol
    private var shortcutsUpdateHandler: ((KeyShortcut) -> Void)?
    
    // MARK: - Computed Properties for Service Data
    
    var availableSounds: [String] {
        soundService.availableSounds
    }
    
    // MARK: - Private Properties
    
    private var cancellables = Set<AnyCancellable>()
    private var timingDebounceTimer: Timer?
    private var executionBlockToken: UUID?
    private var previewMacro: Macro?
    
    // MARK: - Initialization
    
    init(
        macro: Macro,
        isNew: Bool,
        onComplete: ((Macro) async -> Void)? = nil,
        soundService: SoundServiceProtocol,
        notificationService: NotificationServiceProtocol,
        keySequenceRecorderService: KeySequenceRecorderServiceProtocol,
        executorService: MacroExecutorServiceProtocol,
        shortcutsUpdateHandler: ((KeyShortcut) -> Void)? = nil,
        edgeLimitsPreview: EdgeLimitsPreviewing? = nil
    ) {
        self.macro = macro
        self.isNew = isNew
        self.onComplete = onComplete
        self.soundService = soundService
        self.notificationService = notificationService
        self.keySequenceRecorderService = keySequenceRecorderService
        self.executorService = executorService
        self.shortcutsUpdateHandler = shortcutsUpdateHandler
        // The default-arg value is evaluated in the caller's isolation context;
        // since `NoOpEdgeLimitsPreview` is `@MainActor`, instantiate it here in
        // the @MainActor-isolated init body instead.
        self.edgeLimitsPreview = edgeLimitsPreview ?? NoOpEdgeLimitsPreview()

        setupInitialValues()
        setupBindings()
        setupEdgeLimitsPreview()
        setupSequenceRecorderBindings()
    }
    
    // MARK: - Setup Methods
    
    private func setupInitialValues() {
        delayInput = LocalizedFormat.decimal(macro.delay, maxFractionDigits: 0)
        cpsInput = formatCPS(delayMS: macro.delay)
    }
    
    private func setupBindings() {
        // Monitor timing edits for debouncing
        $timingLastEdited
            .debounce(for: .seconds(3), scheduler: RunLoop.main)
            .sink { [weak self] _ in
                self?.finishTimingEdit()
            }
            .store(in: &cancellables)
    }

    private func setupEdgeLimitsPreview() {
        // Show the on-screen edge-zone overlay whenever the user changes any
        // edge-limit setting. dropFirst skips the initial publish so opening
        // the editor doesn't flash a preview unprompted.
        $macro
            .map(\.edgeLimits)
            .removeDuplicates()
            .dropFirst()
            .sink { [weak self] limits in
                self?.edgeLimitsPreview.show(limits: limits)
            }
            .store(in: &cancellables)
    }

    private func setupSequenceRecorderBindings() {
        keySequenceRecorderService.modePublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] mode in
                self?.sequenceRecorderMode = mode
            }
            .store(in: &cancellables)

        keySequenceRecorderService.capturedStepsPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] steps in
                self?.recordedSequenceSteps = steps
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Public Methods
    
    func updateKeyShortcut(_ shortcut: KeyShortcut?) {
        macro.keyShortcut = shortcut ?? .never
        shortcutsUpdateHandler?(macro.keyShortcut)
    }
    
    func testSound(_ soundName: String) async {
        await soundService.playSound(named: soundName)
    }

    func playStartSound() async {
        await testSound(macro.soundOnStart)
    }
    
    func playClickSound() async {
        await testSound(macro.soundOnClick)
    }
    
    func updateDelay(_ newValue: String) {
        delayInput = newValue
        timingLastEdited = Date()
        isEditingTiming = true
        
        if let value = LocalizedFormat.double(from: newValue) {
            macro.delay = value
            cpsInput = formatCPS(delayMS: value)
        }
    }
    
    func updateCPS(_ newValue: String) {
        cpsInput = newValue
        timingLastEdited = Date()
        isEditingTiming = true
        
        if let value = LocalizedFormat.double(from: newValue), value != 0 {
            macro.delay = 1000.0 / value
            delayInput = LocalizedFormat.decimal(macro.delay, maxFractionDigits: 0)
        }
    }
    
    func finishTimingEdit() {
        isEditingTiming = false

        if macro.action.base.type == .keySequence {
            if !macro.delay.isFinite || macro.delay < 1 {
                macro.delay = 100
            }
            delayInput = LocalizedFormat.decimal(macro.delay, maxFractionDigits: 0)
            cpsInput = formatCPS(delayMS: macro.delay)
            return
        }
        
        // Clamp CPS to between 0.00001 and 30
        guard macro.delay.isFinite, macro.delay > 0 else {
            macro.delay = 1000.0 / 30.0
            delayInput = LocalizedFormat.decimal(macro.delay, maxFractionDigits: 0)
            cpsInput = formatCPS(delayMS: macro.delay)
            return
        }

        let currentCPS = 1000.0 / macro.delay
        let clampedCPS = max(min(currentCPS, 30), 0.00001)
        macro.delay = 1000.0 / clampedCPS
        
        delayInput = LocalizedFormat.decimal(macro.delay, maxFractionDigits: 0)
        cpsInput = formatCPS(delayMS: macro.delay)
    }
    
    func toggleIndefiniteRepeat(_ isIndefinite: Bool) {
        macro.repeatCount = isIndefinite ? -1 : 1
    }
    
    func onSoundChanged(_ soundName: String) async {
        await testSound(soundName)
    }
    
    func save() async {
        if keySequenceRecorderService.mode == .continuous {
            stopSequenceRecording()
        } else if keySequenceRecorderService.mode != .idle {
            keySequenceRecorderService.cancelRecording()
            endCaptureSession()
        }
        stopSequencePreview()
        finishTimingEdit()
        await onComplete?(macro)
    }
    
    // MARK: - Mouse Click Action Methods
    
    var mouseClickAction: MouseClickAction? {
        macro.action.base as? MouseClickAction
    }
    
    func updateMouseClickType(_ clickType: ClickType) {
        guard var action = mouseClickAction else { return }
        action.clickType = clickType
        macro.action = AnyMacroAction(action)
    }
    

    func updateMouseRandomMovement(_ enabled: Bool) {
        guard var action = mouseClickAction else { return }
        action.moveMouse = enabled
        macro.action = AnyMacroAction(action)
    }
    
    func updateMouseMoveRange(_ range: Double) {
        guard var action = mouseClickAction else { return }
        action.moveRange = -range...range
        macro.action = AnyMacroAction(action)
    }
    
    func updateMouseFlipY(_ flip: Bool) {
        guard var action = mouseClickAction else { return }
        action.flipY = flip
        macro.action = AnyMacroAction(action)
    }
    
    // MARK: - Key Press Action Methods
    
    var keyPressAction: KeyPressAction? {
        macro.action.base as? KeyPressAction
    }
    
    func updateKeyPressKey(_ shortcut: KeyShortcut) {
        guard var action = keyPressAction else { return }
        action.simulatedKey = shortcut
        macro.action = AnyMacroAction(action)
    }

    // MARK: - Text Input Action Methods

    var textInputAction: TextInputAction? {
        macro.action.base as? TextInputAction
    }

    func updateTextInputText(_ text: String) {
        guard var action = textInputAction else { return }
        action.text = text
        macro.action = AnyMacroAction(action)
    }

    func updateTextInputPerCharacterDelay(_ delay: TimeInterval) {
        guard var action = textInputAction else { return }
        action.perCharacterDelay = max(0, delay)
        macro.action = AnyMacroAction(action)
    }

    // MARK: - Key Sequence Action Methods

    var sequenceAction: SequenceAction? {
        macro.action.base as? SequenceAction
    }

    var orderedSequenceSteps: [SequenceStep] {
        sequenceAction?.chronologicallyOrderedSteps ?? []
    }

    func startSequenceRecording() {
        guard keySequenceRecorderService.mode == .idle else { return }
        beginCaptureSession()
        keySequenceRecorderService.startContinuousRecording()
    }

    func stopSequenceRecording() {
        guard keySequenceRecorderService.mode == .continuous else { return }
        let captured = keySequenceRecorderService.stopRecording()
        appendRecordedSequenceSteps(captured)
        endCaptureSession()
    }

    func addSequenceKey() {
        guard keySequenceRecorderService.mode == .idle else { return }
        beginCaptureSession()
        keySequenceRecorderService.startSingleCapture { [weak self] capturedStep in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.appendSingleSequenceStep(capturedStep)
                self.endCaptureSession()
            }
        }
    }

    func replaceSequenceKey(stepID: UUID) {
        guard keySequenceRecorderService.mode == .idle else { return }
        beginCaptureSession()
        keySequenceRecorderService.startSingleCapture { [weak self] capturedStep in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.updateSequenceAction { action in
                    guard let index = action.steps.firstIndex(where: { $0.id == stepID }) else { return }
                    action.steps[index].payload = capturedStep.payload
                }
                self.endCaptureSession()
            }
        }
    }

    func clearSequenceSteps() {
        updateSequenceAction { $0.steps.removeAll() }
    }

    func deleteSequenceStep(id: UUID) {
        updateSequenceAction { action in
            action.steps.removeAll { $0.id == id }
        }
    }

    func updateSequenceStepStart(id: UUID, milliseconds: Double) {
        updateSequenceAction { action in
            guard let index = action.steps.firstIndex(where: { $0.id == id }) else { return }
            action.steps[index].startOffsetMilliseconds = max(0, milliseconds)
        }
    }

    func updateSequenceStepHold(id: UUID, milliseconds: Double) {
        updateSequenceAction { action in
            guard let index = action.steps.firstIndex(where: { $0.id == id }) else { return }
            action.steps[index].holdDurationMilliseconds = max(1, milliseconds)
        }
    }

    func updateSequenceRepeatPause(_ milliseconds: Double) {
        updateSequenceAction { action in
            action.repeatPauseMilliseconds = max(0, milliseconds)
        }
    }

    func updateSequenceInitialDelay(_ milliseconds: Double) {
        macro.delay = max(1, milliseconds)
        delayInput = LocalizedFormat.decimal(macro.delay, maxFractionDigits: 0)
    }

    func moveSequenceStep(_ draggedID: UUID, before targetID: UUID) {
        guard draggedID != targetID else { return }
        updateSequenceAction { action in
            var ordered = action.chronologicallyOrderedSteps
            let timeSlots = ordered.map(\.startOffsetMilliseconds)
            guard let sourceIndex = ordered.firstIndex(where: { $0.id == draggedID }),
                  let targetIndex = ordered.firstIndex(where: { $0.id == targetID }) else { return }

            let moved = ordered.remove(at: sourceIndex)
            let insertionIndex = min(targetIndex, ordered.count)
            ordered.insert(moved, at: insertionIndex)
            for index in ordered.indices {
                ordered[index].startOffsetMilliseconds = timeSlots[index]
            }
            action.steps = ordered
        }
    }

    func toggleSequencePreview() async {
        if isPreviewingSequence {
            stopSequencePreview()
            return
        }

        guard macro.isValid, sequenceRecorderMode == .idle else { return }

        var preview = macro
        preview.id = UUID()
        preview.isEnabled = true
        preview.keyShortcut = .never
        preview.repeatCount = 1
        preview.notificationPersistence = .none
        preview.soundOnStart = SoundCatalog.noSoundID
        preview.soundOnClick = SoundCatalog.noSoundID

        guard let task = await executorService.executeMacro(preview) else { return }
        previewMacro = preview
        isPreviewingSequence = true

        Task { [weak self] in
            await task.value
            await MainActor.run {
                guard self?.previewMacro?.id == preview.id else { return }
                self?.previewMacro = nil
                self?.isPreviewingSequence = false
            }
        }
    }

    func stopSequencePreview() {
        if let previewMacro, executorService.isActive(previewMacro) {
            executorService.stopMacro(previewMacro)
        }
        previewMacro = nil
        isPreviewingSequence = false
    }

    func cleanupSequenceSession() {
        if keySequenceRecorderService.mode != .idle {
            keySequenceRecorderService.cancelRecording()
        }
        endCaptureSession()
        stopSequencePreview()
    }

    private func updateSequenceAction(_ update: (inout SequenceAction) -> Void) {
        guard var action = sequenceAction else { return }
        update(&action)
        macro.action = AnyMacroAction(action)
    }

    private func appendRecordedSequenceSteps(_ captured: [SequenceStep]) {
        guard !captured.isEmpty else { return }
        updateSequenceAction { action in
            let appendStart = action.steps.isEmpty
                ? 0
                : action.totalDurationMilliseconds + SequenceAction.defaultAppendGapMilliseconds
            let firstStart = captured.map(\.startOffsetMilliseconds).min() ?? 0
            action.steps.append(contentsOf: captured.map { step in
                var rebased = step
                rebased.startOffsetMilliseconds = appendStart + step.startOffsetMilliseconds - firstStart
                return rebased
            })
        }
    }

    private func appendSingleSequenceStep(_ capturedStep: SequenceStep) {
        updateSequenceAction { action in
            let start = action.steps.isEmpty
                ? 0
                : action.totalDurationMilliseconds + SequenceAction.defaultAppendGapMilliseconds
            var step = capturedStep
            step.startOffsetMilliseconds = start
            step.holdDurationMilliseconds = SequenceAction.defaultHoldDurationMilliseconds
            action.steps.append(step)
        }
    }

    private func beginCaptureSession() {
        stopSequencePreview()
        if executionBlockToken == nil {
            executionBlockToken = executorService.acquireExecutionBlock()
        }
    }

    private func endCaptureSession() {
        guard let token = executionBlockToken else { return }
        executorService.releaseExecutionBlock(token)
        executionBlockToken = nil
    }

    // MARK: - Edge Limit Methods

    var edgeLimitsEnabledBinding: Binding<Bool> {
        Binding(
            get: { self.macro.edgeLimits.isEnabled },
            set: { self.macro.edgeLimits.isEnabled = $0 }
        )
    }

    func updateEdgeThreshold(_ value: Double) {
        let clamped = max(EdgeLimitBounds.minThreshold, min(value, EdgeLimitBounds.maxThreshold))
        macro.edgeLimits.threshold = clamped
    }

    func toggleEdgeZone(_ zone: EdgeZone, enabled: Bool) {
        macro.edgeLimits.setZone(zone, enabled: enabled)
    }

    func isEdgeZoneEnabled(_ zone: EdgeZone) -> Bool {
        macro.edgeLimits.isZoneEnabled(zone)
    }
    

    // MARK: - Computed Properties
    
    var delayInputBinding: Binding<String> {
        Binding(
            get: {
                if !self.isEditingTiming {
                    return LocalizedFormat.decimal(self.macro.delay, maxFractionDigits: 0)
                }
                return self.delayInput
            },
            set: { self.updateDelay($0) }
        )
    }
    
    var cpsInputBinding: Binding<String> {
        Binding(
            get: {
                if !self.isEditingTiming {
                    return LocalizedFormat.decimal(1000.0 / self.macro.delay, minFractionDigits: 2, maxFractionDigits: 2)
                }
                return self.cpsInput
            },
            set: { self.updateCPS($0) }
        )
    }
    
    var keyShortcutBinding: Binding<KeyShortcut?> {
        Binding(
            get: { self.macro.keyShortcut },
            set: { self.updateKeyShortcut($0 ?? .never) }
        )
    }
    
    var indefiniteRepeatBinding: Binding<Bool> {
        Binding(
            get: { self.macro.repeatCount == -1 },
            set: { self.toggleIndefiniteRepeat($0) }
        )
    }
    
    var notificationDescription: String {
        switch macro.notificationPersistence {
        case .none:
            return String(localized: "No popups will be shown", comment: "Notification setting description when no macro notifications are shown.")
        case .startAndEnd:
            return String(localized: "Will show a popup when the macro starts and stops", comment: "Notification setting description for start/end notifications.")
        case .whileRunning:
            return String(localized: "Will show a popup the entire time the macro is running", comment: "Notification setting description for while-running notifications.")
        }
    }
    
    // MARK: - Private Methods
    
    private func formatCPS(delayMS: Double) -> String {
        LocalizedFormat.decimal(1000.0 / delayMS, minFractionDigits: 2, maxFractionDigits: 2)
    }
}
