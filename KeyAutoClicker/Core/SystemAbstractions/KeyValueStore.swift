//
//  KeyValueStore.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/8/25.
//

import Foundation

/// A protocol that abstracts a simple key-value storage system, like UserDefaults.
protocol KeyValueStore {
    func bool(forKey: String) -> Bool
    func double(forKey: String) -> Double
    func set(_ value: Any?, forKey: String)
    func removeObject(forKey: String)
    func string(forKey: String) -> String?
    func data(forKey: String) -> Data?
}

/// The production implementation: we just conform UserDefaults to our protocol.
extension UserDefaults: KeyValueStore {}
