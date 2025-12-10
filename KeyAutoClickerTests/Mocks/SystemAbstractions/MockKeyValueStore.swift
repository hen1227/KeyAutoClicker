//
//  MockKeyValueStore.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/8/25.
//

@testable import KeyAutoClicker
import Foundation

/// A mock in-memory store for testing logic that uses UserDefaults.
final class MockKeyValueStore: KeyValueStore {
    
    // The in-memory dictionary
    var store: [String: Any] = [:]
    
    // Inspection properties
    var setCallCount = 0
    var removeObjectCallCount = 0

    func bool(forKey: String) -> Bool {
        return store[forKey] as? Bool ?? false
    }
    
    func double(forKey: String) -> Double {
        // Mimic UserDefaults behavior: return 0.0 if nil or wrong type
        return store[forKey] as? Double ?? 0.0
    }
    
    func set(_ value: Any?, forKey: String) {
        setCallCount += 1
        if let value = value {
            store[forKey] = value
        } else {
            // UserDefaults removes the key if value is nil
            store.removeValue(forKey: forKey)
        }
    }
    
    func removeObject(forKey: String) {
        removeObjectCallCount += 1
        store.removeValue(forKey: forKey)
    }
    
    func string(forKey: String) -> String? {
        return store[forKey] as? String
    }
    
    func data(forKey: String) -> Data? {
        return store[forKey] as? Data
    }
    
    /// A helper function to reset the store between tests.
    func clear() {
        store.removeAll()
        setCallCount = 0
        removeObjectCallCount = 0
    }
}
