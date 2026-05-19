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
    
    // MARK: - Properties
    
    let isNew: Bool
    let onComplete: ((Macro) async -> Void)?
    
    // MARK: - Services

    private let soundService: SoundServiceProtocol
    private let notificationService: NotificationServiceProtocol
    private let edgeLimitsPreview: EdgeLimitsPreviewing
    private var shortcutsUpdateHandler: ((KeyShortcut) -> Void)?
    
    // MARK: - Computed Properties for Service Data
    
    var availableSounds: [String] {
        soundService.availableSounds
    }
    
    // MARK: - Private Properties
    
    private var cancellables = Set<AnyCancellable>()
    private var timingDebounceTimer: Timer?
    
    // MARK: - Initialization
    
    init(
        macro: Macro,
        isNew: Bool,
        onComplete: ((Macro) async -> Void)? = nil,
        soundService: SoundServiceProtocol,
        notificationService: NotificationServiceProtocol,
        shortcutsUpdateHandler: ((KeyShortcut) -> Void)? = nil,
        edgeLimitsPreview: EdgeLimitsPreviewing? = nil
    ) {
        self.macro = macro
        self.isNew = isNew
        self.onComplete = onComplete
        self.soundService = soundService
        self.notificationService = notificationService
        self.shortcutsUpdateHandler = shortcutsUpdateHandler
        // The default-arg value is evaluated in the caller's isolation context;
        // since `NoOpEdgeLimitsPreview` is `@MainActor`, instantiate it here in
        // the @MainActor-isolated init body instead.
        self.edgeLimitsPreview = edgeLimitsPreview ?? NoOpEdgeLimitsPreview()

        setupInitialValues()
        setupBindings()
        setupEdgeLimitsPreview()
    }
    
    // MARK: - Setup Methods
    
    private func setupInitialValues() {
        delayInput = String(format: "%.0f", macro.delay)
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
        
        if let value = Double(newValue) {
            macro.delay = value
            cpsInput = formatCPS(delayMS: value)
        }
    }
    
    func updateCPS(_ newValue: String) {
        cpsInput = newValue
        timingLastEdited = Date()
        isEditingTiming = true
        
        if let value = Double(newValue), value != 0 {
            macro.delay = 1000.0 / value
            delayInput = String(format: "%.0f", macro.delay)
        }
    }
    
    func finishTimingEdit() {
        isEditingTiming = false
        
        // Clamp CPS to between 0.00001 and 30
        guard macro.delay.isFinite, macro.delay > 0 else {
            macro.delay = 1000.0 / 30.0
            delayInput = String(format: "%.0f", macro.delay)
            cpsInput = formatCPS(delayMS: macro.delay)
            return
        }

        let currentCPS = 1000.0 / macro.delay
        let clampedCPS = max(min(currentCPS, 30), 0.00001)
        macro.delay = 1000.0 / clampedCPS
        
        delayInput = String(format: "%.0f", macro.delay)
        cpsInput = formatCPS(delayMS: macro.delay)
    }
    
    func toggleIndefiniteRepeat(_ isIndefinite: Bool) {
        macro.repeatCount = isIndefinite ? -1 : 1
    }
    
    func onSoundChanged(_ soundName: String) async {
        await testSound(soundName)
    }
    
    func save() async {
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
                    return String(format: "%.0f", self.macro.delay)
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
                    return String(format: "%.2f", 1000.0 / self.macro.delay)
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
            return "No popups will be shown"
        case .startAndEnd:
            return "Will show a popup when the macro starts and stops"
        case .whileRunning:
            return "Will show a popup the entire time the macro is running"
        }
    }
    
    // MARK: - Private Methods
    
    private func formatCPS(delayMS: Double) -> String {
        let cps = 1000.0 / delayMS
        return String(format: "%.2f", cps)
    }
}
