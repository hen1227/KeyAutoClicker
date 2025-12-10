//
//  MockWorkspace.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/8/25.
//


@testable import KeyAutoClicker
import Foundation

/// A mock for testing logic that opens URLs.
final class MockWorkspace: WorkspaceOperations {
    
    // Controllable properties
    var openResult: Bool = true
    
    // Inspection properties
    var openedURL: URL?
    var openCallCount = 0
    
    func open(_ url: URL) -> Bool {
        openedURL = url
        openCallCount += 1
        return openResult
    }
}