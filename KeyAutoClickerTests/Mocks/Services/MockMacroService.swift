//
//  MockMacroService.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/7/25.
//

@testable import KeyAutoClicker
import Foundation
import Combine
import XCTest

@MainActor
final class MockMacroService: MacroServiceProtocol {
    
    // MARK: - Controllable Publisher
    
    /// Use this subject in your tests to send new macro arrays.
    let macrosSubject = CurrentValueSubject<[Macro], Never>([])
    
    var macrosPublisher: AnyPublisher<[Macro], Never> {
        macrosSubject.eraseToAnyPublisher()
    }
    
    // MARK: - Protocol-Conforming State
    
    var macros: [Macro] {
        macrosSubject.value
    }
    
    // MARK: - Testable Properties
    
    var loadMacrosCallCount = 0
    var addMacroCallCount = 0
    var updateMacroCallCount = 0
    var deleteMacroCallCount = 0
    var deleteMacrosCallCount = 0
    var duplicateMacroCallCount = 0
    var reorderMacrosCallCount = 0
    var importMacrosCallCount = 0
    var importFromURLCallCount = 0
    var exportMacroCallCount = 0
    var exportAllMacrosCallCount = 0
    
    var lastAddedMacro: Macro?
    var lastUpdatedMacro: Macro?
    var lastDeletedMacroID: UUID?
    
    /// Set this in your test to simulate a throwing error
    var exportMacroError: Error?
    var exportAllMacrosError: Error?

    // MARK: - Protocol Methods
    
    func loadMacros() async {
        loadMacrosCallCount += 1
    }
    
    func addMacro(_ macro: Macro) async {
        addMacroCallCount += 1
        lastAddedMacro = macro
        
        var currentMacros = macrosSubject.value
        currentMacros.append(macro)
        macrosSubject.send(currentMacros)
    }
    
    func updateMacro(_ macro: Macro) async {
        updateMacroCallCount += 1
        lastUpdatedMacro = macro
        
        var currentMacros = macrosSubject.value
        if let index = currentMacros.firstIndex(where: { $0.id == macro.id }) {
            currentMacros[index] = macro
            macrosSubject.send(currentMacros)
        }
    }
    
    func deleteMacro(id: UUID) async {
        deleteMacroCallCount += 1
        lastDeletedMacroID = id
        
        var currentMacros = macrosSubject.value
        currentMacros.removeAll { $0.id == id }
        macrosSubject.send(currentMacros)
    }
    
    func deleteMacros(ids: Set<UUID>) async {
        deleteMacrosCallCount += 1
        
        var currentMacros = macrosSubject.value
        currentMacros.removeAll { ids.contains($0.id) }
        macrosSubject.send(currentMacros)
    }
    
    func duplicateMacro(_ macro: Macro) async {
        duplicateMacroCallCount += 1
        
        var newMacro = macro
        newMacro.id = UUID() // Simulate duplication logic
        newMacro.name = "\(macro.name) Copy"
        
        var currentMacros = macrosSubject.value
        currentMacros.append(newMacro)
        macrosSubject.send(currentMacros)
    }
    
    func reorderMacros(from source: IndexSet, to destination: Int) async {
        reorderMacrosCallCount += 1
        
        var currentMacros = macrosSubject.value
        currentMacros.move(fromOffsets: source, toOffset: destination)
        macrosSubject.send(currentMacros)
    }
    
    func importMacros(_ importedMacros: [Macro], replace: Bool) async {
        importMacrosCallCount += 1
        
        if replace {
            macrosSubject.send(importedMacros)
        } else {
            var currentMacros = macrosSubject.value
            currentMacros.append(contentsOf: importedMacros)
            macrosSubject.send(currentMacros)
        }
    }
    
    var importFromURLError: Error?

    func importFromURL(_ url: URL) async throws {
        importFromURLCallCount += 1
        if let importFromURLError {
            throw importFromURLError
        }
    }
    
    func exportMacro(_ macro: Macro, to url: URL) async throws {
        exportMacroCallCount += 1
        if let exportMacroError {
            throw exportMacroError
        }
    }
    
    func exportAllMacros(to url: URL) async throws {
        exportAllMacrosCallCount += 1
        if let exportAllMacrosError {
            throw exportAllMacrosError
        }
    }
    
    func getMacro(by id: UUID) -> Macro? {
        return macrosSubject.value.first { $0.id == id }
    }
    
    // MARK: - Test Helper
    
    /// Call this in your test's `setUp()`
    func reset() {
        macrosSubject.send([])
        
        loadMacrosCallCount = 0
        addMacroCallCount = 0
        updateMacroCallCount = 0
        deleteMacroCallCount = 0
        deleteMacrosCallCount = 0
        duplicateMacroCallCount = 0
        reorderMacrosCallCount = 0
        importMacrosCallCount = 0
        importFromURLCallCount = 0
        exportMacroCallCount = 0
        exportAllMacrosCallCount = 0
        
        lastAddedMacro = nil
        lastUpdatedMacro = nil
        lastDeletedMacroID = nil
        
        exportMacroError = nil
        exportAllMacrosError = nil
    }
}
