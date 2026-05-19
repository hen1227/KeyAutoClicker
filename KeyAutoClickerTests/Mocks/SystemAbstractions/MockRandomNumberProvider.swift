//
//  MockRandomNumberProvider.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/10/25.
//

@testable import KeyAutoClicker

class MockRandomNumberProvider: RandomNumberProvider {
    var randomValues: [Double] = []
    private var currentIndex = 0
    
    func random(in range: ClosedRange<Double>) -> Double {
        if randomValues.isEmpty {
            return range.lowerBound // Default to lower bound
        }
        let value = randomValues[currentIndex % randomValues.count]
        currentIndex += 1
        return min(max(value, range.lowerBound), range.upperBound)
    }
    
    func reset() {
        currentIndex = 0
    }
}
