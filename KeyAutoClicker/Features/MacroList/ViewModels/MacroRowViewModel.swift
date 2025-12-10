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
    private let executorService: MacroExecutorServiceProtocol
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
            return "No Shortcut"
        }
    }
    
    var cpsText: String {
        formatCPS(delayMS: macro.delay) + " CPS"
    }
    
    var repeatText: String {
        macro.repeatCount == -1 ? "∞" : "\(macro.repeatCount)x"
    }
    
    var hasSounds: Bool {
        macro.soundOnClick != "No Sound" || macro.soundOnStart != "No Sound"
    }
    
    var canRun: Bool {
        guard macro.isEnabled, !isActive else { return false }
        if macro.action.base.type == .keyPress,
           let kp = macro.action.base as? KeyPressAction {
            return !kp.simulatedKey.isNever
        }
        return true
    }
    
    
    var deleteAlertTitle: String {
        "Delete Macro"
    }
    
    var deleteAlertMessage: String {
        "Are you sure you want to delete '\(macro.name)'? This action cannot be undone."
    }
    
    // MARK: - Initialization
    
    init(
        macro: Macro,
        parentViewModel: MacroListViewModel? = nil,
        macroService: MacroServiceProtocol,
        executorService: MacroExecutorServiceProtocol,
        notificationService: NotificationServiceProtocol,
        soundService: SoundServiceProtocol
    ) {
        self.macro = macro
        self.parentViewModel = parentViewModel
        self.macroService = macroService
        self.executorService = executorService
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
            .assign(to: \.isActive, on: self)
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
    
    // MARK: - Drag and Drop
    
    func getDragData() -> NSItemProvider? {
        guard let url = parentViewModel?.exportMacroToTempFile(macro) else { return nil }
        return NSItemProvider(contentsOf: url)
    }
}

