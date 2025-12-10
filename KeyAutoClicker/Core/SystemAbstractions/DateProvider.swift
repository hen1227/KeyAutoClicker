//
//  DateProvider.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/8/25.
//


import Foundation

/// A protocol that abstracts getting the current date and time.
protocol DateProvider {
    func now() -> Date
}

/// Production implementation: Returns the actual current date.
struct SystemDateProvider: DateProvider {
    func now() -> Date {
        return Date()
    }
}
