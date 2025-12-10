//
//  MacroImportTests.swift
//  KeyAutoClickerTests
//
//  Created by Henry Abrahamsen on 12/07/25.
//

import XCTest
@testable import KeyAutoClicker

@MainActor
final class MacroImportTests: XCTestCase {
    var storedMacros: [Macro] = []
    var mockStorage: MockStorageService!
    var service: MacroService!
    
    override func setUp() async throws {
        try await super.setUp()
        mockStorage = MockStorageService()
        service = MacroService(storageService: mockStorage, shouldReset: true)
    }
    
    func testImportRegeneratesIDs() async throws {
        // Given existing macro
        let id = UUID()
        let existingMacro = Macro(id: id, name: "Existing", action: AnyMacroAction(MouseClickAction()))
        await service.addMacro(existingMacro)
        
        // When importing a macro with the SAME ID
        let importedMacro = Macro(id: id, name: "Imported", action: AnyMacroAction(KeyPressAction()))
        await service.importMacros([importedMacro])
        
        // Then
        let macros = service.macros
        XCTAssertEqual(macros.count, 2, "Should have 2 macros")
        
        // Verify IDs are distinct
        let ids = Set(macros.map { $0.id })
        XCTAssertEqual(ids.count, 2, "IDs must be unique")
        XCTAssertTrue(ids.contains(id), "Should still contain the original existing macro ID")
        XCTAssertTrue(ids.contains(where: { $0 != id }), "Should contain a new unique ID")
    }
    
    func testImportForceNewIDsEvenWithoutCollision() async throws {
        // Given NO existing macros
        
        // When importing a macro
        let originalID = UUID()
        let importedMacro = Macro(id: originalID, name: "Imported", action: AnyMacroAction(MouseClickAction()))
        await service.importMacros([importedMacro])
        
        // Then
        let macros = service.macros
        XCTAssertEqual(macros.count, 1)
        XCTAssertNotEqual(macros.first?.id, originalID, "Imported macro should have a NEW ID even if no collision")
    }
}
