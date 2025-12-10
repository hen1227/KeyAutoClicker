//
//  MockAXChecker.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/8/25.
//

@testable import KeyAutoClicker
import Foundation

/// A mock for testing accessibility logic.
final class MockAXChecker: AXChecking {
    
    // Controllable properties for your tests
    var isTrustedResult: Bool = false
    var requestTrustResult: Bool = false
    
    // Inspection properties for your tests
    var isTrustedCallCount = 0
    var requestTrustCallCount = 0
    
    func isTrusted() -> Bool {
        isTrustedCallCount += 1
        return isTrustedResult
    }
    
    func requestTrustWithPrompt() -> Bool {
        requestTrustCallCount += 1
        return requestTrustResult
    }
}
