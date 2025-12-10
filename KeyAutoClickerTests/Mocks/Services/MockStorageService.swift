//
//  MockStorageService.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/7/25.
//

@testable import KeyAutoClicker
import SwiftUI
import Combine
import AppKit
import Foundation // Added for URL

/// A custom error type for testing failure paths.
enum MockStorageError: Error, Equatable {
    case generalTestError
    case importMacroNotStubbed
}

@MainActor
final class MockStorageService: StorageServiceProtocol {

    // MARK: - Call Counts
    var loadMacrosCallCount = 0
    var saveMacrosCallCount = 0
    var exportMacroCallCount = 0
    var importMacroCallCount = 0
    var resetCallCount = 0

    // MARK: - Stubbed Data & State
    
    /// The array of macros to be returned by `loadMacros()`.
    /// This is also set by `saveMacros()` to simulate persistence.
    var mockMacros: [Macro] = []
    
    /// The single macro to be returned by `importMacro()`.
    /// Set this in your test setup to stub the import.
    var mockMacroToImport: Macro?
    
    /// If true, all methods will throw `testError`.
    var shouldThrowError = false
    
    /// The specific error to throw when `shouldThrowError` is true.
    var testError: Error = MockStorageError.generalTestError

    // MARK: - Recorded Arguments
    
    /// The last array of macros passed to `saveMacros()`.
    var lastSavedMacros: [Macro]?
    
    /// The last macro passed to `exportMacro()`.
    var lastExportedMacro: Macro?
    
    /// The last URL passed to `exportMacro()`.
    var lastExportURL: URL?
    
    /// The last URL passed to `importMacro()`.
    var lastImportURL: URL?

    // MARK: - Protocol Implementation

    func loadMacros() async throws -> [Macro] {
        loadMacrosCallCount += 1
        if shouldThrowError {
            throw testError
        }
        return mockMacros
    }
    
    func saveMacros(_ macros: [Macro]) async throws {
        saveMacrosCallCount += 1
        lastSavedMacros = macros // Record the input
        
        if shouldThrowError {
            throw testError
        }
        
        // Simulate successful save by updating the internal state
        mockMacros = macros
    }

    func exportMacro(_ macro: Macro, to url: URL) async throws {
        exportMacroCallCount += 1
        lastExportedMacro = macro
        lastExportURL = url
        
        if shouldThrowError {
            throw testError
        }
        
        // No return value, just pretend the write was successful
    }

    func importMacro(from url: URL) async throws -> Macro {
        importMacroCallCount += 1
        lastImportURL = url
        
        if shouldThrowError {
            throw testError
        }
        
        // Return the stubbed macro if it exists
        if let macroToImport = mockMacroToImport {
            return macroToImport
        }
        
        // If no macro was stubbed, it's a test setup error.
        throw MockStorageError.importMacroNotStubbed
    }
    
    func reset() async throws {
        resetCallCount += 1
        if shouldThrowError {
            throw testError
        }
        mockMacros = []
    }
}
