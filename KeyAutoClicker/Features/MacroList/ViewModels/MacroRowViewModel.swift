//
//  MacroRowViewModel.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 10/31/25.
//

import Foundation
import Combine

@MainActor
final class MacroRowViewModel: ObservableObject {
    // MARK: - Published Properties
    
    @Published var macro: Macro
    @Published var isActive: Bool = false
    @Published var isHovering: Bool = false
    
    // MARK: - UI State
    @Published var showEditSheet: Bool = false
    @Published var showDeleteAlert: Bool = false
    @Published var editingMacro: Macro?
    
    // MARK: - Services
    
    weak var parentViewModel: MacroListViewModel?
    private let macroService: MacroServiceProtocol
    let executorService: MacroExecutorServiceProtocol
    let keySequenceRecorderService: KeySequenceRecorderServiceProtocol
    let notificationService: NotificationServiceProtocol
    let soundService: SoundServiceProtocol
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Computed Properties
    
    var statusColor: String {
        if isActive {
            return "green"
        } else if !macro.isEnabled {
            return "gray"
        } else {
            return "accentColor"
        }
    }
    
    var statusIcon: String {
        macro.action.base.icon
    }
    
    var actionDescription: String {
        macro.actionDescription
    }
    
    var shortcutDescription: String {
        if !macro.keyShortcut.isNever {
            return macro.keyShortcut.displayString
        } else {
            return String(localized: "No Shortcut", comment: "Macro row display when no keyboard shortcut is assigned.")
        }
    }
    
    var timingText: String {
        if let textInputAction = macro.action.base as? TextInputAction {
            return formatTypingSpeed(perCharacterDelay: textInputAction.perCharacterDelay)
        }

        if let sequenceAction = macro.action.base as? SequenceAction {
            return String(
                localized: "\(LocalizedFormat.decimal(sequenceAction.totalDurationMilliseconds, maxFractionDigits: 0)) ms",
                comment: "Macro row duration label for a key sequence."
            )
        }

        return String(localized: "\(formatCPS(delayMS: macro.delay)) CPS", comment: "Macro row speed label. CPS means clicks per second.")
    }
    
    var repeatText: String {
        macro.repeatCount == -1 ? "∞" : "\(macro.repeatCount)x"
    }
    
    var hasSounds: Bool {
        !SoundCatalog.isNoSound(macro.soundOnClick) || !SoundCatalog.isNoSound(macro.soundOnStart)
    }
    
    var canRun: Bool {
        guard macro.isEnabled, !isActive else { return false }
        if macro.action.base.type == .keySequence {
            return macro.isValid
        }
        if macro.action.base.type == .keyPress,
           let kp = macro.action.base as? KeyPressAction {
            return !kp.simulatedKey.isNever
        }
        return true
    }
    
    
    var deleteAlertTitle: String {
        String(localized: "Delete Macro", comment: "Delete confirmation dialog title.")
    }
    
    var deleteAlertMessage: String {
        String(localized: "Are you sure you want to delete '\(macro.name)'? This action cannot be undone.", comment: "Delete confirmation message. The variable is a user-created macro name.")
    }
    
    // MARK: - Initialization
    
    init(
        macro: Macro,
        parentViewModel: MacroListViewModel? = nil,
        macroService: MacroServiceProtocol,
        executorService: MacroExecutorServiceProtocol,
        keySequenceRecorderService: KeySequenceRecorderServiceProtocol,
        notificationService: NotificationServiceProtocol,
        soundService: SoundServiceProtocol
    ) {
        self.macro = macro
        self.parentViewModel = parentViewModel
        self.macroService = macroService
        self.executorService = executorService
        self.keySequenceRecorderService = keySequenceRecorderService
        self.notificationService = notificationService
        self.soundService = soundService
        
        setupBindings()
    }
    
    deinit {
        // Clean up subscriptions
        cancellables.forEach { $0.cancel() }
        cancellables.removeAll()
    }
    
    // MARK: - Setup
    
    private func setupBindings() {
        // Subscribe to active executions from executor service
        executorService.activeExecutionsPublisher
            .map { [weak self] activeExecutions in
                guard let self = self else { return false }
                return activeExecutions[self.macro.id] == true
            }
            .sink { [weak self] isActive in
                self?.isActive = isActive
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Actions
    
    func toggleExecution() {
        Task {
            if isActive {
                stop()
            } else {
                await run()
            }
        }
    }
    
    func run() async {
        await parentViewModel?.executeMacro(macro)
    }
    
    func stop() {
        parentViewModel?.stopMacro(macro)
    }
    
    // MARK: - Edit Actions
    
    func edit() {
        if let parentViewModel = parentViewModel {
            // Use parent's sheet management for consistency
            parentViewModel.openEditSheet(for: macro)
        } else {
            // Fallback to local sheet management
            editingMacro = macro
            showEditSheet = true
        }
    }
    
    func closeEditSheet() {
        showEditSheet = false
        editingMacro = nil
    }
    
    // MARK: - Delete Actions
    
    func promptDelete() {
        showDeleteAlert = true
    }
    
    func confirmDelete() {
        showDeleteAlert = false
        // Delay the actual deletion slightly to allow the dialog to dismiss properly
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            Task {
                await self.delete()
            }
        }
    }
    
    func cancelDelete() {
        showDeleteAlert = false
    }
    
    private func delete() async {
        await parentViewModel?.deleteMacro(macro)
    }
    
    // MARK: - Other Actions
    
    func duplicate() async {
        await parentViewModel?.duplicateMacro(macro)
    }
    
    func toggleEnabled() async {
        await parentViewModel?.toggleMacroEnabled(macro)
    }

    func setEnabled(_ enabled: Bool) async {
        await parentViewModel?.setMacro(macro, enabled: enabled)
    }
    
    func export() async {
        await parentViewModel?.exportMacro(macro)
    }
    
    func updateMacro(_ updatedMacro: Macro) async {
        // Update locally first
        self.macro = updatedMacro
        
        // Then update in parent
        await self.parentViewModel?.updateMacro(updatedMacro)
    }
    
    // MARK: - Hover State
    
    func setHovering(_ hovering: Bool) {
        isHovering = hovering
    }

    private func formatTypingSpeed(perCharacterDelay: TimeInterval) -> String {
        guard perCharacterDelay.isFinite, perCharacterDelay > 0 else {
            return String(localized: "No delay", comment: "Typing speed label when no per-character delay is configured.")
        }

        let charactersPerSecond = 1.0 / perCharacterDelay
        let compactValue = LocalizedFormat.decimal(charactersPerSecond, maxFractionDigits: 2)

        return String(localized: "\(compactValue) chars/sec", comment: "Typing speed label. The variable is a localized number; chars/sec means characters per second.")
    }
    
    // MARK: - Drag and Drop
    
    func getDragData() -> NSItemProvider? {
        guard let url = parentViewModel?.exportMacroToTempFile(macro) else { return nil }
        return NSItemProvider(contentsOf: url)
    }
}
