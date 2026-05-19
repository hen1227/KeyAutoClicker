//
//  AppDelegate.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 10/31/25.
//

import SwiftUI
import Combine

class AppDelegate: NSObject, NSApplicationDelegate {
    
    // MARK: - Properties
    
    private var statusBarItem: NSStatusItem!
    private var popoverController: NSPopover!
    private var statusBarHostingController: NSHostingController<StatusBarView>?
    private var cancellables = Set<AnyCancellable>()
    private var hasFinishedLaunching = false
    
    // Services to be injected
    var macroExecutorService: MacroExecutorServiceProtocol?
    var macroService: MacroService?
    var appCoordinator: AppCoordinatorProtocol?
    var permissionService: PermissionServiceProtocol? {
        didSet {
            if hasFinishedLaunching {
                checkInitialPermissions()
            }
        }
    }
    var settingsService: SettingsServiceProtocol? {
        didSet {
            setupSettingsBindings()
        }
    }
    
    // MARK: - App Lifecycle
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        setupStatusBar()
        hasFinishedLaunching = true
        checkInitialPermissions()
        
        if CommandLine.arguments.contains("--uitesting-show-main-window") {
            NSApp.activate(ignoringOtherApps: true)
            appCoordinator?.showMainWindow()
        }
    }
    
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        // Keep app running in menu bar even if window is closed, IF the setting is enabled
        if let settingsService = settingsService {
            return !settingsService.settings.keepRunningOnClose
        }
        
        // Default behavior if service not ready (shouldn't happen usually): quit
        return true
    }
    
    // MARK: - Status Bar Setup
    
    private func setupStatusBar() {
        statusBarItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        
        if let button = statusBarItem.button {
            let image = NSImage(named: "JustCursorTemplate")
            image?.size = NSSize(width: 20, height: 20)
            button.image = image
            button.action = #selector(togglePopover)
            button.target = self
        }
        
        popoverController = NSPopover()
        // popoverController.contentSize will be determined by the contentViewController
        popoverController.behavior = .transient
    }
    
    @MainActor func setupStatusBarView() {
        // We now need both services
        guard let macroExecutorService = macroExecutorService,
              let appCoordinator = appCoordinator,
              let macroService = macroService else {
            // Log warning: Services not available for status bar
            return
        }
                
        // Create the ViewModel with all its dependencies
        let statusBarViewModel = StatusBarViewModel(
            macroExecutorService: macroExecutorService,
            macroService: macroService,
            appCoordinator: appCoordinator
        )
        
        // Create the View with the ViewModel
        let statusBarView = StatusBarView(viewModel: statusBarViewModel)
        
        // Host the view
        statusBarHostingController = NSHostingController(rootView: statusBarView)
        popoverController.contentViewController = statusBarHostingController
        
        // Setup observations
        setupStatusBindings()
    }
    // MARK: - Actions
    
    @MainActor @objc private func togglePopover() {
        // Setup view if needed
        if statusBarHostingController == nil && macroExecutorService != nil {
            setupStatusBarView()
        }
        
        if let button = statusBarItem.button {
            if popoverController.isShown {
                popoverController.performClose(nil)
            } else {
                // Ensure we have a content VC
                if popoverController.contentViewController == nil {
                    // Try to setup again
                    setupStatusBarView()
                }
                
                // Only show if we successfully set up the VC to avoid crash
                if popoverController.contentViewController != nil {
                     popoverController.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
                }
            }
        }
    }
    
    @MainActor
    func showMainWindow() {
        // Delegate to the coordinator
        appCoordinator?.showMainWindow()
        
        // Close popover when showing main window
        if popoverController.isShown {
            popoverController.performClose(nil)
        }
    }
    
    // MARK: - Permissions
    
    private func checkInitialPermissions() {
        Task {
            guard let permissionService = permissionService else { return }
            
            let hasPermission = await permissionService.hasAccessibilityPermission()
            if !hasPermission {
                await showPermissionAlert()
            }
        }
    }
    
    @MainActor
    private func showPermissionAlert() async {
        let alert = NSAlert()
        alert.messageText = "System Permissions Required"
        alert.informativeText = """
            KeyAutoClicker requires system access to perform custom clicking and typing actions.
            
            You'll be prompted to grant permission in System Settings.
            """
        alert.addButton(withTitle: "Grant Permission")
        alert.addButton(withTitle: "Later")
        
        if alert.runModal() == .alertFirstButtonReturn {
            await permissionService?.requestAccessibilityPermission()
        }
    }
    // MARK: - Status Bar Updates
    
    private func setupStatusBindings() {
        guard let macroExecutorService = macroExecutorService else { return }
        
        macroExecutorService.activeExecutionsPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] activeExecutions in
                let isAnyActive = activeExecutions.values.contains(true)
                self?.updateStatusIcon(isActive: isAnyActive)
            }
            .store(in: &cancellables)
    }
    
    private func setupSettingsBindings() {
        guard let settingsService = settingsService else { return }
        
        settingsService.settingsPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] settings in
                self?.updateStatusBarVisibility(show: settings.showInMenuBar)
            }
            .store(in: &cancellables)
            
        // Initial check
        updateStatusBarVisibility(show: settingsService.settings.showInMenuBar)
    }
    
    private func updateStatusBarVisibility(show: Bool) {
        statusBarItem?.isVisible = show
        
        // If meant to be "in background" (menu bar only), we could use .accessory
        // But the user might want the Main Window + Menu Bar.
        // So we stick to .regular for now unless specifically asked for "Menu Bar Mode".
    }
    
    private func updateStatusIcon(isActive: Bool) {
        guard let button = statusBarItem.button else { return }
        
        let imageName = "JustCursorTemplate"
        guard let originalImage = NSImage(named: imageName) else { return }
        originalImage.size = NSSize(width: 20, height: 20)
        
        if isActive {
            // Create green tinted version
            let greenImage = originalImage.tinted(color: .green)
            button.image = greenImage
        } else {
            // Default black/white template
            originalImage.isTemplate = true
            button.image = originalImage
        }
    }
}

// MARK: - NSImage Extension

extension NSImage {
    func tinted(color: NSColor) -> NSImage {
        let image = self.copy() as! NSImage
        image.lockFocus()
        
        color.set()
        
        let imageRect = NSRect(origin: .zero, size: image.size)
        imageRect.fill(using: .sourceAtop)
        
        image.unlockFocus()
        image.isTemplate = false
        
        return image
    }
}
