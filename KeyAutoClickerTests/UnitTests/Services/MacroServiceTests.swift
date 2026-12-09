//
//  MacroServiceTests.swift
//  KeyAutoClickerTests
//
//  Created by Henry Abrahamsen on 11/23/25.
//

import XCTest
import Combine
@testable import KeyAutoClicker

@MainActor
final class MacroServiceTests: XCTestCase {
    
    var sut: MacroService!
    var mockStorageService: MockStorageService!
    var cancellables: Set<AnyCancellable>!
    
    override func setUp() {
        super.setUp()
        mockStorageService = MockStorageService()
        sut = MacroService(storageService: mockStorageService)
        cancellables = []
    }
    
    override func tearDown() {
        sut = nil
        mockStorageService = nil
        cancellables = nil
        super.tearDown()
    }
    
    func testLoadMacros() async {
        // Given
        let expectedMacros = [
            Macro(name: "Test 1", action: AnyMacroAction(MouseClickAction())),
            Macro(name: "Test 2", action: AnyMacroAction(KeyPressAction()))
        ]
        mockStorageService.mockMacros = expectedMacros
        
        // When
        await sut.loadMacros()
        
        // Then
        XCTAssertEqual(sut.macros.count, 2)
        XCTAssertEqual(sut.macros.first?.name, "Test 1")
    }
    
    func testAddMacro() async {
        // Given
        let newMacro = Macro(name: "New Macro", action: AnyMacroAction(MouseClickAction()))
        
        // When
        await sut.addMacro(newMacro)
        
        // Then
        XCTAssertEqual(sut.macros.count, 1)
        XCTAssertEqual(sut.macros.first?.id, newMacro.id)
        XCTAssertTrue(mockStorageService.saveMacrosCallCount > 0)
    }
    
    func testUpdateMacro() async {
        // Given
        let originalMacro = Macro(name: "Original", action: AnyMacroAction(MouseClickAction()))
        await sut.addMacro(originalMacro)
        
        var updatedMacro = originalMacro
        updatedMacro.name = "Updated"
        
        // When
        await sut.updateMacro(updatedMacro)
        
        // Then
        XCTAssertEqual(sut.macros.first?.name, "Updated")
        XCTAssertTrue(mockStorageService.saveMacrosCallCount > 0)
    }
    
    func testDeleteMacro() async {
        // Given
        let macro = Macro(name: "To Delete", action: AnyMacroAction(MouseClickAction()))
        await sut.addMacro(macro)
        
        // When
        await sut.deleteMacro(id: macro.id)
        
        // Then
        XCTAssertTrue(sut.macros.isEmpty)
        XCTAssertTrue(mockStorageService.saveMacrosCallCount > 0)
    }
    
    func testDuplicateMacro() async {
        // Given
        let macro = Macro(name: "Original", action: AnyMacroAction(MouseClickAction()))
        await sut.addMacro(macro)
        
        // When
        await sut.duplicateMacro(macro)
        
        // Then
        XCTAssertEqual(sut.macros.count, 2)
        XCTAssertEqual(
            sut.macros.last?.name,
            String(localized: "\(macro.name) Copy", comment: "Default duplicated macro name.")
        )
        XCTAssertNotEqual(sut.macros.first?.id, sut.macros.last?.id)
    }
    
    func testImportMacros_WithDuplicateIDs_GeneratesNewID() async {
        // Given
        let originalID = UUID()
        let existingMacro = Macro(id: originalID, name: "Existing", action: AnyMacroAction(MouseClickAction()))
        await sut.addMacro(existingMacro)
        
        // Create an imported macro with the SAME ID but different name to verify append vs overwrite
        let importedMacro = Macro(id: originalID, name: "Imported", action: AnyMacroAction(MouseClickAction()))
        
        // When
        // replace: false means append
        await sut.importMacros([importedMacro], replace: false)
        
        // Then
        XCTAssertEqual(sut.macros.count, 2)
        
        // The first one should be unchanged
        XCTAssertEqual(sut.macros[0].id, originalID)
        XCTAssertEqual(sut.macros[0].name, "Existing")
        
        // The second one should be the imported one, but with a NEW ID
        XCTAssertNotEqual(sut.macros[1].id, originalID)
        XCTAssertEqual(sut.macros[1].name, "Imported")
        XCTAssertTrue(mockStorageService.saveMacrosCallCount > 0)
    }
}
