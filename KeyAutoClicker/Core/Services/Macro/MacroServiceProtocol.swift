//
//  MacroServiceProtocol.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/6/25.
//


import Foundation
import Combine

@MainActor
protocol MacroServiceProtocol: AnyObject {
    // MARK: - Current State
    
    /// Publisher that emits the current list of macros whenever it changes.
    var macrosPublisher: AnyPublisher<[Macro], Never> { get }
    
    /// The current list of macros.
    var macros: [Macro] { get }

    // MARK: - Lifecycle
    
    /// Loads macros from persistent storage.
    /// This should be called at app launch.
    func loadMacros() async

    // MARK: - CRUD
    
    /// Adds a new macro to the list and saves it.
    /// - Parameter macro: The macro to add.
    func addMacro(_ macro: Macro) async
    
    /// Updates an existing macro in the list and saves the changes.
    /// - Parameter macro: The macro with updated values. The `id` must match an existing macro.
    func updateMacro(_ macro: Macro) async
    
    /// Deletes a macro by its ID.
    /// - Parameter id: The UUID of the macro to delete.
    func deleteMacro(id: UUID) async
    
    /// Deletes multiple macros by their IDs.
    /// - Parameter ids: A set of UUIDs representing the macros to delete.
    func deleteMacros(ids: Set<UUID>) async
    
    /// Duplicates an existing macro, appending "Copy" to its name.
    /// - Parameter macro: The macro to duplicate.
    func duplicateMacro(_ macro: Macro) async
    
    /// Reorders macros within the list.
    /// - Parameters:
    ///   - source: The indices of the macros to move.
    ///   - destination: The destination index.
    func reorderMacros(from source: IndexSet, to destination: Int) async

    // MARK: - Import / Export
    
    /// Imports a list of macros.
    /// - Parameters:
    ///   - importedMacros: The list of macros to import.
    ///   - replace: If `true`, replaces the existing list. If `false`, appends to the existing list.
    func importMacros(_ importedMacros: [Macro], replace: Bool) async
    
    /// Imports macros from a file URL.
    /// - Parameter url: The file URL to import from (usually a .json file).
    func importFromURL(_ url: URL) async throws
    
    /// Exports a single macro to a specific URL.
    /// - Parameters:
    ///   - macro: The macro to export.
    ///   - url: The destination URL.
    func exportMacro(_ macro: Macro, to url: URL) async throws
    
    /// Exports all macros to a specific URL.
    /// - Parameter url: The destination URL.
    func exportAllMacros(to url: URL) async throws

    // MARK: - Query
    
    /// Retrieves a macro by its ID.
    /// - Parameter id: The UUID of the macro to find.
    /// - Returns: The macro if found, otherwise `nil`.
    func getMacro(by id: UUID) -> Macro?
}
