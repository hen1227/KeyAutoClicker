//
//  KeyAutoClickerApp.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/18/25.
//

import SwiftUI

@main
struct KeyAutoClickerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var appViewModel = AppViewModel()
    
    init() {
        // Setup happens after init but before body
    }
    
    var body: some Scene {
        Window("KeyAutoClicker", id: "main") {
            MacroListView(
                appCoordinator: appViewModel.appCoordinator,
                inputListener: appViewModel.inputListener,
                keySequenceRecorderService: appViewModel.keySequenceRecorderService,
                macroService: appViewModel.macroService,
                storageService: appViewModel.storageService,
                executorService: appViewModel.macroExecutorService,
                permissionService: appViewModel.permissionService,
                notificationService: appViewModel.notificationService,
                soundService: appViewModel.soundService,
                settingsService: appViewModel.settingsService,
                supportPurchaseService: appViewModel.supportPurchaseService
            )
                .tabItem {
                    Label("Macros", systemImage: "list.bullet")
                }
                .tag(0)
                .frame(minWidth: 500, minHeight: 300)
                .task {
                    // Use task to ensure everything is initialized
                    await MainActor.run {
                        NSWindow.allowsAutomaticWindowTabbing = false
                        setupAppDelegate()
                    }
                }
                .overlay {
                    SettingsBridge(coordinator: appViewModel.appCoordinator)
                }
        }
        .windowStyle(HiddenTitleBarWindowStyle())
        .windowToolbarStyle(UnifiedCompactWindowToolbarStyle())
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("About KeyAutoClicker") {
                    appViewModel.showAbout()
                }
            }
            
            CommandGroup(after: .appInfo) {
                Button("Stop All") {
                    appViewModel.stopAllActivities()
                }
                .keyboardShortcut(".", modifiers: [.command])
            }
        }
        
        Settings {
            SettingsView(soundService: appViewModel.soundService,
                         storageService: appViewModel.storageService,
                         permissionService: appViewModel.permissionService,
                         notificationService: appViewModel.notificationService,
                         settingsService: appViewModel.settingsService,
                         macroService: appViewModel.macroService,
                         macroExecutorService: appViewModel.macroExecutorService,
                         supportPurchaseService: appViewModel.supportPurchaseService)
        }
    }
    
    private func setupAppDelegate() {
        // Inject services into AppDelegate now that they exist. `appDelegate` (vended by
        // @NSApplicationDelegateAdaptor) and every AppViewModel service below are
        // non-optional, so the old `!= nil` checks here could never be false — they only
        // produced the two "comparing non-optional to nil" compiler warnings and masked the
        // fact that this method's setup always runs unconditionally.
        appDelegate.macroExecutorService = appViewModel.macroExecutorService
        appDelegate.macroService = appViewModel.macroService
        appDelegate.appCoordinator = appViewModel.appCoordinator
        appDelegate.settingsService = appViewModel.settingsService

        appDelegate.setupStatusBarView()

        // Deterministically activate the app and bring the main window to front/key now
        // that appCoordinator actually exists. showMainWindow() itself calls
        // NSApp.activate(ignoringOtherApps:) before locating and keying the "main" window.
        // This used to be attempted from AppDelegate.applicationDidFinishLaunching, gated
        // behind --uitesting-show-main-window, but appCoordinator is always nil at that
        // point (it's injected here, later) so that code path never actually ran —
        // including during UI tests. Doing it unconditionally here also removes any
        // reliance on macOS's implicit default activation-on-launch behavior, which is not
        // guaranteed for every launch context (e.g. session/state restore, or being resumed
        // in the background).
        appViewModel.appCoordinator.showMainWindow()
    }
}
