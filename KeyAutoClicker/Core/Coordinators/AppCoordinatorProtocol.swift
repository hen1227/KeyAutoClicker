//
//  AppCoordinatorProtocol.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/7/25.
//

import Foundation

@MainActor
protocol AppCoordinatorProtocol: AnyObject {
    var showingMacroEditor: Bool { get set }
    var editingMacro: Macro? { get set }
    var openSettingsHandler: (() -> Void)? { get set }
    
    func showMainWindow()
    func quitApp()
    func openMacroEditor(for macro: Macro?)
    func closeMacroEditor()
    func openSettings()
    func showAbout()
    func presentImportDialog() -> [URL]?
    func presentExportDialog(filename: String) -> URL?
}
