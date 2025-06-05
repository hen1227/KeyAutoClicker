//
//  KeyAutoClickerApp.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/18/25.
//


// KeyAutoClickerApp.swift
import SwiftUI

@main
struct KeyAutoClickerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var appState = AppStateViewModel.shared
    
    var body: some Scene {
        Window("KeyAutoClicker", id: "main") {
            ContentView()
                .environmentObject(appState)
                .frame(minWidth: 600, minHeight: 550)
                .onAppear {
                    NSWindow.allowsAutomaticWindowTabbing = false
                }
        }
        // TODO: Make it so that it can't have multiple windows
        .windowStyle(HiddenTitleBarWindowStyle())
        .windowToolbarStyle(UnifiedCompactWindowToolbarStyle())
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("About KeyAutoClicker") {
                    appDelegate.showAbout()
                }
            }
            
            CommandGroup(after: .appInfo) {
                Button("Stop All") {
                    appState.stopAllActivities()
                }
            }
        }
        
        Settings {
            SettingsView()
                .environmentObject(appState)
        }
    }
}

// App Delegate for status bar and system integration
class AppDelegate: NSObject, NSApplicationDelegate, ObservableObject {
    var statusBarItem: NSStatusItem!
    var popoverController: NSPopover!
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        setupStatusBar()
        requestAccessibilityPermissions()
//        setupEventMonitoring()
    }
    
    private func setupStatusBar() {
        statusBarItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        
        if let button = statusBarItem.button {
//            button.image = NSImage(systemSymbolName: "keyboard", accessibilityDescription: "KeyAutoClicker")
            let image = NSImage(named: "Icon")
            image?.size = NSSize(width: 20, height: 20)
            button.image = image
            button.action = #selector(togglePopover)
        }
        
        popoverController = NSPopover()
        popoverController.contentSize = NSSize(width: 300, height: 300)
        popoverController.behavior = .transient
        popoverController.contentViewController = NSHostingController(
            rootView: StatusBarView()
                .environmentObject(AppStateViewModel.shared)
        )
    }
    
    @objc func togglePopover() {
        if let button = statusBarItem.button {
            if popoverController.isShown {
                popoverController.performClose(nil)
            } else {
                popoverController.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            }
        }
    }
    
    func showAbout() {
        let alert = NSAlert()
        alert.messageText = "KeyAutoClicker"
        // TODO: Populate this with more meaningful information, maybe make it more than an alert
        alert.informativeText = "Version 2.0\n\nA utility for automating keyboard and mouse actions on macOS."
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }
    
    func requestAccessibilityPermissions() {
        let options: NSDictionary = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        let accessEnabled = AXIsProcessTrustedWithOptions(options)
        
        AppStateViewModel.shared.hasAccessibilityPermission = accessEnabled

        if !accessEnabled {
            let alert = NSAlert()
            alert.messageText = "Accessibility Permissions Required"
            alert.informativeText = "KeyAutoClicker needs accessibility permissions to monitor and control keyboard and mouse events."
            alert.addButton(withTitle: "Open System Settings")
            alert.addButton(withTitle: "Later")
            
            if alert.runModal() == .alertFirstButtonReturn {
                let prefURL = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
                NSWorkspace.shared.open(prefURL)
            }
        }
    }
    
//    private func setupEventMonitoring() {
//        EventMonitor.shared.start()
//    }
}
