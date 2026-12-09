//
//  StorageService.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 10/31/25.
//

import Foundation

final class StorageService: StorageServiceProtocol {
    private let applicationSupportFolderName: String

    init(applicationSupportFolderName: String = "KeyAutoClicker") {
        self.applicationSupportFolderName = applicationSupportFolderName
    }

    func exportMacro(_ macro: Macro, to url: URL) async throws {
        let data = try JSONEncoder().encode(macro)
        try data.write(to: url, options: [.atomic])
    }
    
    func importMacro(from url: URL) async throws -> Macro {
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(Macro.self, from: data)
    }
    
    static let shared = StorageService()
    
    private var macrosFileURL: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(applicationSupportFolderName, isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("macros.json")
    }
    
    func saveMacros(_ macros: [Macro]) async throws {
        let data = try JSONEncoder().encode(macros)
        try data.write(to: macrosFileURL, options: [.atomic])
    }
    
    func loadMacros() async throws -> [Macro] {
        let data = try Data(contentsOf: macrosFileURL)
        return try JSONDecoder().decode([Macro].self, from: data)
    }
    
    func reset() async throws {
        try? FileManager.default.removeItem(at: macrosFileURL)
    }
}
