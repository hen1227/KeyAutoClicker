//
//  MockDateProvider.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/8/25.
//


@testable import KeyAutoClicker
import Foundation

/// A mock for "time-traveling" in tests.
final class MockDateProvider: DateProvider {
    
    /// Set this property in our test to control what "now" is.
    var currentDate: Date
    
    init(date: Date = Date()) {
        self.currentDate = date
    }
    
    func now() -> Date {
        return currentDate
    }
    
    /// A helper function to advance time during a test.
    func advance(by timeInterval: TimeInterval) {
        currentDate = currentDate.addingTimeInterval(timeInterval)
    }
}
