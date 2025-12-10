//
//  RandomNumberProvider.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/10/25.
//

import Foundation

protocol RandomNumberProvider {
    /// Returns a random number within a given range.
    func random(in range: ClosedRange<Double>) -> Double
}

/// Production implementation: Returns a real random number.
struct SystemRandomNumberProvider: RandomNumberProvider {
    func random(in range: ClosedRange<Double>) -> Double {
        return Double.random(in: range)
    }
}
