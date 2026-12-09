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
        
        self.settingsService = SettingsService(userDefaults: .standard)
        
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
