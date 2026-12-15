//
//  AppViewModel.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/1/25.
//

import SwiftUI
import Combine

@MainActor
final class AppViewModel: ObservableObject {
    
    // MARK: - Services (Initialized once for the app)
    
    let appCoordinator: AppCoordinatorProtocol
    let inputListener: InputListenerProtocol
    let keySequenceRecorderService: KeySequenceRecorderServiceProtocol
    let soundService: SoundServiceProtocol
    let storageService: StorageServiceProtocol
    let permissionService: PermissionServiceProtocol
    let notificationService: NotificationServiceProtocol
    let settingsService: SettingsService
    let supportPurchaseService: SupportPurchaseServiceProtocol
    let macroExecutorService: MacroExecutorServiceProtocol
    let macroService: MacroService
    
    // MARK: - App-level state only
    
    @Published var hasAccessibilityPermission: Bool = false
    
    // MARK: - Private Properties
    
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Initialization
    
    init() {
        let processArguments = ProcessInfo.processInfo.arguments
        let isUITesting = processArguments.contains("--uitesting")

        self.appCoordinator = AppCoordinator()
        self.inputListener = InputListener()
        self.keySequenceRecorderService = KeySequenceRecorderService()
        
        // UI tests get their own defaults suite, mirroring the separate
        // Application Support folder StorageService uses below. Without this the
        // tests read whatever global stop key the developer has configured, so
        // assertions about default settings fail on a machine that has ever
        // changed one.
        self.settingsService = SettingsService(
            userDefaults: Self.settingsDefaults(processArguments: processArguments)
        )
        
        self.storageService = StorageService(
            applicationSupportFolderName: isUITesting ? "KeyAutoClicker-UITests" : "KeyAutoClicker"
        )
        self.notificationService = NotificationService()
#if DEBUG
        self.supportPurchaseService = DisabledSupportPurchaseService()
#else
        self.supportPurchaseService = SupportPurchaseService()
#endif
        
        self.soundService = SoundService(settingsService: self.settingsService)
        self.permissionService = PermissionService(notificationService: self.notificationService)
        
        // Check for UI Testing reset flag
        let shouldReset = processArguments.contains("--reset-state")
        self.macroService = MacroService(storageService: self.storageService, shouldReset: shouldReset)
        
        self.macroExecutorService = MacroExecutorService(
            notificationService: self.notificationService,
            soundService: self.soundService,
            settingsService: self.settingsService,
            permissionService: self.permissionService
        )
        
        setupBindings()
        supportPurchaseService.start()
        checkInitialPermissions()
    }
    
    /// The defaults store the settings service should read and write.
    ///
    /// Under `--uitesting` this is a dedicated suite rather than
    /// `UserDefaults.standard`, so a test run neither reads nor overwrites the
    /// real app's settings. `--reset-state` empties that suite first, which is
    /// what lets tests assert against `SettingsStruct.default`.
    private static func settingsDefaults(processArguments: [String]) -> UserDefaults {
        guard processArguments.contains("--uitesting") else { return .standard }

        let suiteName = "KeyAutoClicker-UITests"
        if processArguments.contains("--reset-state") {
            UserDefaults.standard.removePersistentDomain(forName: suiteName)
        }
        return UserDefaults(suiteName: suiteName) ?? .standard
    }

    // MARK: - Setup
    
    private func setupBindings() {
        // Only monitor app-level concerns like permissions
        permissionService.hasAccessibilityPermissionPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] hasPermission in
                self?.hasAccessibilityPermission = hasPermission
            }
            .store(in: &cancellables)
    }
    
    private func checkInitialPermissions() {
        Task {
            // On the very first launch, actually ask the system rather than only
            // reading the cached status. The request is what registers the app with
            // TCC, and without it KeyAutoClicker is missing from Privacy & Security >
            // Accessibility when the user goes there to turn it on. This is the system
            // prompt, not a launch-blocking alert of ours; the in-window guidance
            // stays the way the user is walked through granting access.
            if permissionService.isFirstPermissionRequest {
                hasAccessibilityPermission = await permissionService.requestAccessibilityPermission()
            } else {
                hasAccessibilityPermission = await permissionService.hasAccessibilityPermission()
            }
        }
    }
    
    // MARK: - App-level Actions
    
    func requestPermissions() async {
        _ = await permissionService.requestAccessibilityPermission()
    }
    
    func stopAllActivities() {
        macroExecutorService.stopAllMacros()
    }
    
    func showAbout() {
        appCoordinator.showAbout()
    }
}
