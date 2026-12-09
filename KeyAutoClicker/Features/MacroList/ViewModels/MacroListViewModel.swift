//
//  MacroListViewModel.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 10/31/25.
//

import Foundation
import Combine
import UniformTypeIdentifiers
import OSLog

@MainActor
final class MacroListViewModel: ObservableObject {
    // MARK: - Published Properties
    
    @Published private(set) var macros: [Macro] = []
    
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var selectedMacroID: UUID?
    @Published private(set) var activeExecutions: [UUID: Bool] = [:]
    @Published var hasAccessibilityPermission = false
    
    // MARK: - UI State Properties
    @Published var editingMacro: Macro?
    @Published var showingEditor = false
    @Published var isDropTargeted = false
    @Published var showErrorAlert = false
    @Published private(set) var supportPurchaseState: SupportPurchaseState
    
    // MARK: - Services
    
    let macroService: MacroServiceProtocol
    private let settingsService: SettingsServiceProtocol
    private let storageService: StorageServiceProtocol
    private let permissionService: PermissionServiceProtocol
    
    // Non private services
    let executorService: MacroExecutorServiceProtocol
    let notificationService: NotificationServiceProtocol
    let soundService: SoundServiceProtocol
    let supportPurchaseService: SupportPurchaseServiceProtocol
    
    private let inputListener: InputListenerProtocol
    let keySequenceRecorderService: KeySequenceRecorderServiceProtocol
    private let coordinator: AppCoordinatorProtocol
    
    // MARK: - Cancellables
    
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Computed Properties
    
    var macroCount: Int {
        macros.count
    }
    
    var hasActiveMacros: Bool {
        activeExecutions.values.contains(true)
    }
    
    var activeMacroCount: Int {
        activeExecutions.values.filter { $0 }.count
    }
    
    var errorAlertMessage: String {
        errorMessage ?? String(localized: "An error occurred", comment: "Generic error alert message.")
    }
    
    init(
        macroService: MacroServiceProtocol,
        settingsService: SettingsServiceProtocol? = nil,
        storageService: StorageServiceProtocol,
        executorService: MacroExecutorServiceProtocol,
        permissionService: PermissionServiceProtocol,
        notificationService: NotificationServiceProtocol,
        soundService: SoundServiceProtocol,
        supportPurchaseService: SupportPurchaseServiceProtocol,
        inputListener: InputListenerProtocol,
        keySequenceRecorderService: KeySequenceRecorderServiceProtocol,
        coordinator: AppCoordinatorProtocol
    ) {
        self.macroService = macroService
        self.settingsService = settingsService ?? SettingsService()
        self.storageService = storageService
        self.executorService = executorService
        self.permissionService = permissionService
        self.notificationService = notificationService
        self.soundService = soundService
        self.supportPurchaseService = supportPurchaseService
        self.inputListener = inputListener
        self.keySequenceRecorderService = keySequenceRecorderService
        self.coordinator = coordinator
        self.supportPurchaseState = supportPurchaseService.state
        
        setupBindings()
        supportPurchaseService.start()
    }
    
    // MARK: - Setup
    
    private func setupBindings() {
        // Subscribe to the Single Source of Truth
        macroService.macrosPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] newMacros in
                self?.macros = newMacros
                self?.setupShortcuts()
            }
            .store(in: &cancellables)
        
        
        // Subscribe to executor service active status
        executorService.activeExecutionsPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] activeStatus in
                self?.activeExecutions = activeStatus
            }
            .store(in: &cancellables)
        
        // Subscribe to permission changes
        permissionService.hasAccessibilityPermissionPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] hasPermission in
                self?.hasAccessibilityPermission = hasPermission
                if hasPermission {
                    self?.setupShortcuts()
                }
            }
            .store(in: &cancellables)
        
        // Handle error message changes
        $errorMessage
            .map { $0 != nil }
            .sink { [weak self] hasError in
                self?.showErrorAlert = hasError
            }
            .store(in: &cancellables)
        
        // Handle selection changes
        $selectedMacroID
            .compactMap { $0 }
            .sink { [weak self] id in
                self?.handleMacroSelection(id)
            }
            .store(in: &cancellables)
            
        // Subscribe to settings changes for global stop key
        settingsService.settingsPublisher
            .map { $0.globalStopShortcut }
            .removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.setupShortcuts()
                self?.objectWillChange.send() // Trigger UI update since computed property depends on settings
            }
            .store(in: &cancellables)

        supportPurchaseService.statePublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] state in
                self?.supportPurchaseState = state
            }
            .store(in: &cancellables)
    }
    
    func setupShortcuts() {
        inputListener.clear()

        // Register Global Stop Shortcut first so it wins over macro shortcuts.
        let stopShortcut = settingsService.settings.effectiveGlobalStopShortcut
        if !stopShortcut.isNever {
            inputListener.register(shortcut: stopShortcut) { [weak self] in
                Task { @MainActor [weak self] in
                    self?.stopAllMacros()
                }
            }
        }

        for macro in macros where macro.isEnabled && macro.isValid {
            let shortcut = macro.keyShortcut
            guard !shortcut.isNever else { continue }
            guard shortcut != stopShortcut else { continue }

            inputListener.register(shortcut: shortcut) { [weak self] in
                Task { @MainActor [weak self] in
                    await self?.executeMacro(macro)
                }
            }
        }

        inputListener.start()
    }
    
    var globalStopShortcut: KeyShortcut {
        get { settingsService.settings.effectiveGlobalStopShortcut }
        set { settingsService.updateGlobalShortcut(newValue) }
    }
    
    // MARK: - Macro Operations
    
    func addMacro(_ macro: Macro) async {
        await macroService.addMacro(macro)
        selectedMacroID = macro.id
    }
    
    func updateMacro(_ macro: Macro) async {
        await macroService.updateMacro(macro)
    }
    
    func deleteMacro(_ macro: Macro) async {
        if isActive(macro) {
            stopMacro(macro)
        }
        await macroService.deleteMacro(id: macro.id)
    }
    
    func duplicateMacro(_ macro: Macro) async {
        await macroService.duplicateMacro(macro)
    }
    
    func moveMacros(from source: IndexSet, to destination: Int) async {
        await macroService.reorderMacros(from: source, to: destination)
    }
    
    func toggleMacroEnabled(_ macro: Macro) async {
        await setMacro(macro, enabled: !macro.isEnabled)
    }

    func setMacro(_ macro: Macro, enabled: Bool) async {
        guard macro.isEnabled != enabled else { return }

        var updatedMacro = macro
        updatedMacro.isEnabled = enabled

        if !enabled, isActive(macro) {
            stopMacro(macro)
        }

        await macroService.updateMacro(updatedMacro)
    }
    
    // MARK: - UI State Management
    
    func handleMacroSelection(_ id: UUID) {
        if let macro = macros.first(where: { $0.id == id }) {
            editingMacro = macro
            showingEditor = true
            // Clear the selection after a small delay to prevent re-triggering
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                self.selectedMacroID = nil
            }
        }
    }
    
    func openEditSheet(for macro: Macro) {
        editingMacro = macro
        showingEditor = true
    }
    
    func closeEditSheet() {
        showingEditor = false
        editingMacro = nil
        setupShortcuts()
    }
    
    func dismissErrorAlert() {
        errorMessage = nil
        showErrorAlert = false
    }
    
    func createQuickMacro(type: QuickMacroType) {
        let newMacro: Macro
        
        switch type {
        case .autoClicker:
            newMacro = Macro(
                name: String(localized: "Auto Clicker", comment: "Default macro name for an auto-clicker macro."),
                action: AnyMacroAction(MouseClickAction())
            )
        case .autoKeyPress:
            newMacro = Macro(
                name: String(localized: "Auto Key Press", comment: "Default macro name for an automatic key press macro."),
                action: AnyMacroAction(KeyPressAction())
            )
        case .textInput:
            var macro = Macro(
                name: String(localized: "Type Text", comment: "Default macro name for a text input macro."),
                action: AnyMacroAction(TextInputAction())
            )
            // Text input is single-shot — typing the body 20× isn't useful.
            macro.repeatCount = 1
            newMacro = macro
        case .keySequence:
            var macro = Macro(
                name: String(localized: "Key Sequence", comment: "Default macro name for a timed key sequence."),
                action: AnyMacroAction(SequenceAction())
            )
            macro.repeatCount = 1
            newMacro = macro
        }
        
        openEditSheet(for: newMacro)
    }
    
    // MARK: - Execution
    
    func executeMacro(_ macro: Macro) async {
        guard !executorService.isExecutionBlocked else {
            return
        }

        // First check cached permission
        if !hasAccessibilityPermission {
            // If no cached permission, do a fresh check
            await permissionService.refreshPermissionStatus()
            
            // If still no permission, request it
            if !permissionService.hasAccessibilityPermission {
                await permissionService.requestAccessibilityPermission()
                return
            }
        }
        
        // Check if permission might be stale (optional)
        if permissionService.shouldRefreshPermissionStatus {
            await permissionService.refreshPermissionStatus()
            
            // Check again after refresh
            if !permissionService.hasAccessibilityPermission {
                await permissionService.requestAccessibilityPermission()
                return
            }
        }
        
        // Now execute the macro
        _ = await executorService.executeMacro(macro)
    }
    
    func stopMacro(_ macro: Macro) {
        executorService.stopMacro(macro)
    }
    
    func stopAllMacros() {
        executorService.stopAllMacros()
    }

    func prepareSupportModalPresentation() {
        executorService.setExecutionBlocked(true)
    }

    func finishSupportModalPresentation() {
        executorService.setExecutionBlocked(false)
    }

    func loadSupportProducts() async {
        await supportPurchaseService.loadProducts()
    }

    func purchaseSupport() async {
        await supportPurchaseService.purchaseSupport()
    }

    func restoreSupportPurchases() async {
        await supportPurchaseService.restorePurchases()
    }
    
    func isActive(_ macro: Macro) -> Bool {
        executorService.isActive(macro)
    }
    
    // MARK: - Import/Export
    
    func importMacros() async {
        guard let urls = coordinator.presentImportDialog() else { return }
        await importFromURLs(urls)
    }
    
    func exportMacro(_ macro: Macro) async {
        let filename = "\(macro.name).json"
        guard let url = coordinator.presentExportDialog(filename: filename) else { return }
        
        do {
            try await macroService.exportMacro(macro, to: url)
        } catch {
            errorMessage = String(localized: "Failed to export: \(error.localizedDescription)", comment: "Error message shown when exporting one macro fails.")
        }
    }
    
    func exportAllMacros() async {
        guard let url = coordinator.presentExportDialog(filename: "ExportedMacros.json") else { return }
        
        do {
            try await macroService.exportAllMacros(to: url)
        } catch {
            errorMessage = String(localized: "Failed to export: \(error.localizedDescription)", comment: "Error message shown when exporting macros fails.")
        }
    }
    
    func exportMacroToTempFile(_ macro: Macro) -> URL? {
        let tempDir = FileManager.default.temporaryDirectory
        let fileURL = tempDir.appendingPathComponent("\(macro.name).json")
        
        do {
            let data = try JSONEncoder().encode(macro)
            try data.write(to: fileURL)
            return fileURL
        } catch {
            errorMessage = String(localized: "Failed to create temp file: \(error.localizedDescription)", comment: "Error message shown when creating a temporary export file fails.")
            return nil
        }
    }
    
    // MARK: - Drag and Drop
    
    func handleFileDrop(providers: [NSItemProvider]) async {
        var urls: [URL] = []
        
        for provider in providers {
            if provider.canLoadObject(ofClass: URL.self) {
                do {
                    let url: URL = try await withCheckedThrowingContinuation { continuation in
                        _ = provider.loadObject(ofClass: URL.self) { object, error in
                            if let error = error {
                                continuation.resume(throwing: error)
                            } else if let url = object {
                                continuation.resume(returning: url)
                            } else {
                                continuation.resume(throwing: NSError(
                                    domain: "MacroListViewModel",
                                    code: 0,
                                    userInfo: [NSLocalizedDescriptionKey: String(localized: "Failed to load URL", comment: "Error description when a dropped file URL cannot be loaded.")]
                                ))
                            }
                        }
                    }
                    
                    // Security-scoped URLs need to be handled
                    if url.startAccessingSecurityScopedResource() {
                         urls.append(url)
                    } else {
                         urls.append(url)
                    }
                } catch {
                     Logger.recorder.error("Failed to load dropped file: \(error, privacy: .public)")
                }
            } else if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
                // Fallback for when loadObject doesn't work but we have a file URL identifier
                do {
                    if let item = try await provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier) as? URL {
                        if item.startAccessingSecurityScopedResource() {
                            urls.append(item)
                        } else {
                            urls.append(item)
                        }
                    } else if let data = try await provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier) as? Data {
                        // Sometimes we get bookmark data
                        let url = URL(dataRepresentation: data, relativeTo: nil)
                        if let url = url {
                             if url.startAccessingSecurityScopedResource() {
                                 urls.append(url)
                             } else {
                                 urls.append(url)
                             }
                        }
                    }
                } catch {
                    Logger.macroList.error("Fallback load failed: \(error, privacy: .public)")
                }
            }
        }
        
        if !urls.isEmpty {
            await importFromURLs(urls)
        }
    }
    
    func importFromURLs(_ urls: [URL]) async  {
        for url in urls {
            do {
                try await macroService.importFromURL(url)
            } catch {
                await MainActor.run {
                    errorMessage = String(localized: "Failed to import \(url.lastPathComponent): \(error.localizedDescription)", comment: "Error message shown when importing a macro file fails. The first variable is a file name.")
                }
            }
            // always balance the startAccessingSecurityScopedResource
            url.stopAccessingSecurityScopedResource()
        }
    }
    
    // MARK: - Settings
    
    func openSettings() {
        coordinator.openSettings()
    }
    
    func requestAccessibilityPermission() async {
        await permissionService.requestAccessibilityPermission()
    }

    func refreshAccessibilityPermission() async {
        await permissionService.refreshPermissionStatus()
    }
}

// MARK: - Supporting Types

enum QuickMacroType {
    case autoClicker
    case autoKeyPress
    case textInput
    case keySequence
}
