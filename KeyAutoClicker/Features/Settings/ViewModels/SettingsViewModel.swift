//
//  SettingsViewModel.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 10/31/25.
//

import SwiftUI
import Combine
import ServiceManagement
import OSLog

@MainActor
final class SettingsViewModel: ObservableObject {
    
    // MARK: - Published Properties
    
    @Published var hasAccessibilityPermission: Bool = false
    @Published var showResetAlert: Bool = false
    @Published var exportSuccessful: Bool = false
    @Published var importSuccessful: Bool = false
    @Published private(set) var supportPurchaseState: SupportPurchaseState
    // MARK
    @Published var settings: SettingsStruct {
        didSet {
            if settings != oldValue {
                settingsService.updateSettings(settings)
            }
        }
    }
    
    // MARK: - Services
    
    // MARK: - Services
    
    private let settingsService: SettingsServiceProtocol
    private let soundService: SoundServiceProtocol
    private let storageService: StorageServiceProtocol
    private let permissionService: PermissionServiceProtocol
    private let notificationService: NotificationServiceProtocol
    private let macroService: MacroServiceProtocol
    private let macroExecutorService: MacroExecutorServiceProtocol?
    private let supportPurchaseService: SupportPurchaseServiceProtocol
    
    // MARK: - Callbacks
    
    var onMacrosChanged: (([Macro]) -> Void)?
    var onQuitRequested: (() -> Void)?
    
    // MARK: - Private Properties
    
    private var cancellables = Set<AnyCancellable>()
    private var macros: [Macro] = []
    
    
    // MARK: - Initialization
    
    init(
        soundService: SoundServiceProtocol,
        storageService: StorageServiceProtocol,
        permissionService: PermissionServiceProtocol,
        notificationService: NotificationServiceProtocol,
        settingsService: SettingsServiceProtocol,
        macroService: MacroServiceProtocol,
        macroExecutorService: MacroExecutorServiceProtocol? = nil,
        supportPurchaseService: SupportPurchaseServiceProtocol,
        macros: [Macro] = []
    ) {
        self.soundService = soundService
        self.storageService = storageService
        self.permissionService = permissionService
        self.notificationService = notificationService
        self.settingsService = settingsService
        self.macroService = macroService
        self.macroExecutorService = macroExecutorService
        self.supportPurchaseService = supportPurchaseService
        
        self.settings = settingsService.settings
        self.supportPurchaseState = supportPurchaseService.state
        
        // Sync notification placement to ensure service matches settings
        notificationService.setPlacement(self.settings.notificationPlacement)
        notificationService.setCompactMode(self.settings.useCompactNotifications)
        
        self.macros = macros
        
        setupBindings()
        supportPurchaseService.start()
        Task {
            await checkPermissions()
        }
    }
    
    // MARK: - Setup
    
    private func setupBindings() {
        // Monitor permission changes
        permissionService.hasAccessibilityPermissionPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] hasPermission in
                self?.hasAccessibilityPermission = hasPermission
            }
            .store(in: &cancellables)
        
        settingsService.settingsPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] newSettingsFromService in
                // Only update if it's different from our local copy
                // to avoid re-triggering the 'didSet' observer.
                if self?.settings != newSettingsFromService {
                    self?.settings = newSettingsFromService
                }
            }
            .store(in: &cancellables)
            
        // Keep local macros in sync just in case we need them for export (though we could fetch from service)
        macroService.macrosPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] newMacros in
                self?.macros = newMacros
            }
            .store(in: &cancellables)

        supportPurchaseService.statePublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] state in
                self?.supportPurchaseState = state
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Public Methods
    
    func testSound() {
        Task {
            await soundService.playSound(named: "Pop")
        }
    }
    
    func exportMacros() {
        let savePanel = NSSavePanel()
        savePanel.allowedContentTypes = [.json]
        savePanel.nameFieldStringValue = "KeyAutoClicker_Macros_\(Date().ISO8601Format()).json"
        savePanel.title = String(localized: "Export Macros", comment: "Save panel title for exporting macros.")
        savePanel.message = String(localized: "Choose where to save your macros", comment: "Save panel message for exporting macros.")
        
        savePanel.begin { [weak self] response in
            guard let self = self else { return }
            
            if response == .OK, let url = savePanel.url {
                Task {
                    do {
                        try await self.macroService.exportAllMacros(to: url)
                        
                        await MainActor.run {
                            self.exportSuccessful = true
                            
                            // Reset success indicator after 2 seconds
                            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                                self.exportSuccessful = false
                            }
                        }
                    } catch {
                        Logger.settingsViewModel.error("Export failed: \(error, privacy: .public)")
                        // Could show error notification here
                    }
                }
            }
        }
    }
    
    func importMacros() {
        let openPanel = NSOpenPanel()
        openPanel.allowedContentTypes = [.json]
        openPanel.allowsMultipleSelection = false
        openPanel.canChooseDirectories = false
        openPanel.title = String(localized: "Import Macros", comment: "Open panel title for importing macros.")
        openPanel.message = String(localized: "Select a KeyAutoClicker macros file to import", comment: "Open panel message for importing macros.")
        
        openPanel.begin { [weak self] response in
            guard let self = self else { return }
            
            if response == .OK, let url = openPanel.url {
                Task {
                    await self.importFromURL(url)
                }
            }
        }
    }
    
    func importFromURL(_ url: URL) async {
        do {
            try await macroService.importFromURL(url)
            
            await MainActor.run {
                self.importSuccessful = true
                
                // Reset success indicator after 2 seconds
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                    self.importSuccessful = false
                }
            }
        } catch {
            Logger.settingsViewModel.error("Import failed: \(error, privacy: .public)")
            // Could show error notification here
        }
    }
    
    func resetAllSettings() {
        // Reset UserDefaults via the service
        settingsService.resetToDefaults()
        notificationService.setPlacement(settingsService.settings.notificationPlacement)
        notificationService.setCompactMode(settingsService.settings.useCompactNotifications)
        
        // Clear macros via service
        Task {
            await macroService.importMacros([], replace: true)
        }
    }
    
    func checkPermissions() async {
        hasAccessibilityPermission = await permissionService.hasAccessibilityPermission()
    }
    
    func openAccessibilityPreferences() {
        permissionService.openAccessibilityPreferences()
    }
    
    func configureLaunchAtLogin(_ enable: Bool) {
        // Use SMAppService for modern launch at login
        // This requires the app to be distributed through the App Store
        // or properly notarized for direct distribution
        
        // For now, just save the preference
        UserDefaults.standard.set(enable, forKey: "startWithSystem")
    }
    
    func updateMacros(_ newMacros: [Macro]) {
        self.macros = newMacros
    }
    
    // MARK: - Settings Setters
    
    func updateGlobalStopShortcut(_ shortcut: KeyShortcut) {
        settingsService.updateGlobalShortcut(shortcut)
    }
    
    func setNotificationPlacement(_ placement: NotificationPlacement) {
        settingsService.set(notificationPlacement: placement)
        notificationService.setPlacement(placement)
        
        // Show example notification
        notificationService.showPopup(
            title: String(localized: "Placement Changed", comment: "Preview notification title after notification placement changes."),
            subtitle: String(localized: "Notifications will appear here", comment: "Preview notification subtitle after notification placement changes."),
            metadata: nil,
            style: .success,
            duration: 2.0,
            id: UUID()
        )
    }
    
    func setCompactNotifications(_ enabled: Bool) {
        var newSettings = settings
        newSettings.useCompactNotifications = enabled
        settings = newSettings // Triggers didSet -> settingsService.updateSettings
        notificationService.setCompactMode(enabled)
        
        // Show example notification
        notificationService.showPopup(
            title: enabled
                ? String(localized: "Compact Mode Enabled", comment: "Preview notification title when compact notifications are enabled.")
                : String(localized: "Compact Mode Disabled", comment: "Preview notification title when compact notifications are disabled."),
            subtitle: String(localized: "This is how notifications will look", comment: "Preview notification subtitle after compact notification setting changes."),
            metadata: nil,
            style: .success,
            duration: 2.0,
            id: UUID()
        )
    }
    
    func setShowInMenuBar(_ enabled: Bool) {
        settingsService.set(showInMenuBar: enabled)
    }
    
    func setShowInDock(_ enabled: Bool) {
        settingsService.set(showInDock: enabled)
    }
    
    func setKeepRunningOnClose(_ enabled: Bool) {
        settingsService.set(keepRunningOnClose: enabled)
    }
    
    func setStartWithSystem(_ enabled: Bool) {
        settingsService.set(startWithSystem: enabled)
    }
    
    // MARK: - App Info
    
    var appVersion: String {
        AppInfo.fullVersionString
    }
    
    func openGitHubRepo() {
        if let url = URL(string: "https://github.com/hen1227/KeyAutoClicker") {
            NSWorkspace.shared.open(url)
        }
    }

    func requestAppStoreReview() {
        AppReviewRequester.requestReview()
    }

    func prepareSupportModalPresentation() {
        macroExecutorService?.setExecutionBlocked(true)
    }

    func finishSupportModalPresentation() {
        macroExecutorService?.setExecutionBlocked(false)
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
}

extension Logger {
    static let settingsViewModel = Logger(subsystem: Bundle.main.bundleIdentifier ?? "KeyAutoClicker", category: "SettingsViewModel")
}
