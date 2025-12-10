//
//  MockAppCoordinator.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/7/25.
//

@testable import KeyAutoClicker
import Foundation
import XCTest

@MainActor
final class MockAppCoordinator: AppCoordinatorProtocol {
    
    
    // MARK: - Protocol State
    
    @Published var showingMacroEditor: Bool = false
    @Published var editingMacro: Macro?
    
    var openSettingsHandler: (() -> Void)?
    
    // MARK: - Testable Properties
    
    var showMainWindowCallCount = 0
    var quitAppCallCount = 0
    var openMacroEditorCallCount = 0
    var closeMacroEditorCallCount = 0
    var openSettingsCallCount = 0
    var showAboutCallCount = 0
    var presentImportDialogCallCount = 0
    var presentExportDialogCallCount = 0
    
    /// Set this in your test to simulate the user picking files.
    var mockImportURLs: [URL]? = nil
    
    /// Set this in your test to simulate the user choosing a save location.
    var mockExportURL: URL? = nil

    // MARK: - Protocol Methods
    
    func showMainWindow() {
        showMainWindowCallCount += 1
    }
    
    func quitApp() {
        quitAppCallCount += 1
    }
    
    func openMacroEditor(for macro: Macro?) {
        openMacroEditorCallCount += 1
        self.editingMacro = macro
        self.showingMacroEditor = true
    }
    
    func closeMacroEditor() {
        closeMacroEditorCallCount += 1
        self.editingMacro = nil
        self.showingMacroEditor = false
    }
    
    func openSettings() {
        openSettingsCallCount += 1
    }
    
    func showAbout() {
        showAboutCallCount += 1
    }
    
    func presentImportDialog() -> [URL]? {
        presentImportDialogCallCount += 1
        return mockImportURLs
    }
    
    func presentExportDialog(filename: String) -> URL? {
        presentExportDialogCallCount += 1
        return mockExportURL
    }
    
    // MARK: - Test Helper
    
    /// Call this in your test's `setUp()`
    func reset() {
        showingMacroEditor = false
        editingMacro = nil
        
        showMainWindowCallCount = 0
        quitAppCallCount = 0
        openMacroEditorCallCount = 0
        closeMacroEditorCallCount = 0
        openSettingsCallCount = 0
        showAboutCallCount = 0
        presentImportDialogCallCount = 0
        presentExportDialogCallCount = 0
        
        mockImportURLs = nil
        mockExportURL = nil
    }
}
