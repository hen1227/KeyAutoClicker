//
//  AppCoordinator.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/7/25.
//

import SwiftUI
import Combine
import AppKit
import UniformTypeIdentifiers

@MainActor
final class AppCoordinator: ObservableObject, AppCoordinatorProtocol {
    
    // MARK: - Navigation State
    @Published var showingMacroEditor = false
    @Published var editingMacro: Macro?
    
    
    var openSettingsHandler: (() -> Void)?
    
    // MARK: - App Lifecycle Actions
    
    func showMainWindow() {
        // Activate the app to bring it to the foreground
        NSApp.activate(ignoringOtherApps: true)
        
        // Find and show the main window by its ID
        for window in NSApplication.shared.windows {
            if window.identifier?.rawValue == "main" {
                window.makeKeyAndOrderFront(nil)
                return // Found it
            }
        }
    }
    
    func quitApp() {
        NSApplication.shared.terminate(nil)
    }
    
    // MARK: - Navigation Actions
    
    func openMacroEditor(for macro: Macro? = nil) {
        editingMacro = macro
        showingMacroEditor = true
    }
    
    func closeMacroEditor() {
        showingMacroEditor = false
        editingMacro = nil
    }
    
    func openSettings() {
        UserDefaults.standard.removeObject(forKey: "initialSettingsTab")
        openSettingsHandler?()
    }

    func showAbout() {
        UserDefaults.standard.set("about", forKey: "initialSettingsTab")
        openSettingsHandler?()
    }
    
    // MARK: - File Dialogs
    
    func presentImportDialog() -> [URL]? {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.allowedContentTypes = [.json]
        panel.message = String(localized: "Choose one or more macro files to import", comment: "Open panel message for importing one or more macro JSON files.")
        
        if panel.runModal() == .OK {
            return panel.urls
        }
        return nil
    }
    
    func presentExportDialog(filename: String) -> URL? {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = filename
        panel.message = String(localized: "Export macro as JSON", comment: "Save panel message for exporting a macro JSON file.")
        
        if panel.runModal() == .OK {
            return panel.url
        }
        return nil
    }
}

extension Notification.Name {
    static let openSettingsRequested = Notification.Name("OpenSettingsRequested")
}
