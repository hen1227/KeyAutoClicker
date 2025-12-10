//
//  StorageServiceProtocol.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 10/31/25.
//

import Foundation


protocol StorageServiceProtocol {
    func saveMacros(_ macros: [Macro]) async throws
    func loadMacros() async throws -> [Macro]
    func exportMacro(_ macro: Macro, to url: URL) async throws
    func importMacro(from url: URL) async throws -> Macro
    func reset() async throws
}
