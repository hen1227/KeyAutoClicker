//
//  MacroService.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/1/25.
//

import Foundation
import Combine
import OSLog

@MainActor
final class MacroService: ObservableObject, MacroServiceProtocol {
    
    // MARK: - Singleton
    
    static let shared = MacroService()
    
    // MARK: - Published Properties
    
    @Published private(set) var macros: [Macro] = []
    
    // MARK: - Publishers
    
    var macrosPublisher: AnyPublisher<[Macro], Never> {
        $macros.eraseToAnyPublisher()
    }
    
    // MARK: - Services
    
    private let storageService: StorageServiceProtocol
    
    // MARK: - Private Properties
    
    private var isLoaded = false
    
    // MARK: - Initialization
    
    init(storageService: StorageServiceProtocol = StorageService.shared, shouldReset: Bool = false) {
        self.storageService = storageService
        
        Task {
            if shouldReset {
                try? await storageService.reset()
            }
            await loadMacros()
        }
    }
    
    // MARK: - Public Methods
    
    /// Loads macros from persistent storage.
    /// This should be called at app launch.
    func loadMacros() async {
        guard !isLoaded else { return }
        
        do {
            let loadedMacros = try await storageService.loadMacros()
            await MainActor.run {
                self.macros = loadedMacros
                self.isLoaded = true
            }
        } catch {
            Logger.macroService.error("Failed to load macros: \(error, privacy: .public)")
            self.isLoaded = true // Prevent repeated load attempts
        }
    }
    
    /// Adds a new macro to the list and saves it.
    /// - Parameter macro: The macro to add.
    func addMacro(_ macro: Macro) async {
        macros.append(macro)
        await saveMacros()
    }
    
    /// Updates an existing macro in the list and saves the changes.
    /// - Parameter macro: The macro with updated values. The `id` must match an existing macro.
    func updateMacro(_ macro: Macro) async {
        if let index = macros.firstIndex(where: { $0.id == macro.id }) {
            macros[index] = macro
            await saveMacros()
        }
    }
    
    /// Deletes a macro by its ID.
    /// - Parameter id: The UUID of the macro to delete.
    func deleteMacro(id: UUID) async {
        macros.removeAll { $0.id == id }
        await saveMacros()
    }
    
    /// Deletes multiple macros by their IDs.
    /// - Parameter ids: A set of UUIDs representing the macros to delete.
    func deleteMacros(ids: Set<UUID>) async {
        macros.removeAll { ids.contains($0.id) }
        await saveMacros()
    }
    
    /// Imports a list of macros.
    /// - Parameters:
    ///   - importedMacros: The list of macros to import.
    ///   - replace: If `true`, replaces the existing list. If `false`, appends to the existing list.
    func importMacros(_ importedMacros: [Macro], replace: Bool = false) async {
        if replace {
            macros = importedMacros
        } else {
            var macrosToAppend: [Macro] = []
            
            for var macro in importedMacros {
                // Always generate a new ID to treat imported macros as completely new
                macro.id = UUID()
                
                macrosToAppend.append(macro)
            }
            macros.append(contentsOf: macrosToAppend)
        }
        await saveMacros()
    }
    
    /// Imports macros from a file URL.
    /// - Parameter url: The file URL to import from (usually a .json file).
    func importFromURL(_ url: URL) async throws {
        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        
        if let macros = try? decoder.decode([Macro].self, from: data) {
            await importMacros(macros, replace: false)
        } else if let macro = try? decoder.decode(Macro.self, from: data) {
            await importMacros([macro], replace: false)
        } else {
            throw NSError(
                domain: "MacroService",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: String(localized: "Invalid file format", comment: "Import error for a malformed macro file.")]
            )
        }
    }
    
    /// Exports a single macro to a specific URL.
    /// - Parameters:
    ///   - macro: The macro to export.
    ///   - url: The destination URL.
    func exportMacro(_ macro: Macro, to url: URL) async throws {
        try await storageService.exportMacro(macro, to: url)
    }
    
    /// Exports all macros to a specific URL.
    /// - Parameter url: The destination URL.
    func exportAllMacros(to url: URL) async throws {
        let data = try JSONEncoder().encode(macros)
        try data.write(to: url, options: [.atomic])
    }
    
    /// Duplicates an existing macro with a localized copy name.
    /// - Parameter macro: The macro to duplicate.
    func duplicateMacro(_ macro: Macro) async {
        macros.append(macro.duplicate())
        await saveMacros()
    }
    
    /// Reorders macros within the list.
    /// - Parameters:
    ///   - source: The indices of the macros to move.
    ///   - destination: The destination index.
    func reorderMacros(from source: IndexSet, to destination: Int) async {
        macros.move(fromOffsets: source, toOffset: destination)
        await saveMacros()
    }
    
    /// Retrieves a macro by its ID.
    /// - Parameter id: The UUID of the macro to find.
    /// - Returns: The macro if found, otherwise `nil`.
    func getMacro(by id: UUID) -> Macro? {
        return macros.first { $0.id == id }
    }
    
    // MARK: - Private Methods
    
    private func saveMacros() async {
        do {
            try await storageService.saveMacros(macros)
        } catch {
            Logger.macroService.error("Failed to save macros: \(error, privacy: .public)")
        }
    }
}

extension Logger {
    static let macroService = Logger(subsystem: Bundle.main.bundleIdentifier ?? "KeyAutoClicker", category: "MacroService")
}
