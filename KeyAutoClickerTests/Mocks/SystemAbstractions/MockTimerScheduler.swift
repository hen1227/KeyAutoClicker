//
//  MockTimerScheduler.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/8/25.
//


@testable import KeyAutoClicker
import Foundation

/// A mock for testing timer-based logic.
final class MockTimerScheduler: TimerScheduling {
    
    // Inspection properties
    var scheduledInterval: TimeInterval?
    var scheduledRepeats: Bool?
    var scheduledAction: (() -> Void)?
    var scheduleCallCount = 0
    
    /// Stores all timers that have been created by the scheduler.
    private(set) var timers: [MockTimerCancellable] = []
    
    // The mock timer it returns
    private(set) var lastTimer: MockTimerCancellable?

    func schedule(interval: TimeInterval, repeats: Bool, action: @escaping () -> Void) -> TimerCancellable {
        scheduledInterval = interval
        scheduledRepeats = repeats
        scheduledAction = action
        scheduleCallCount += 1
        
        let mockTimer = MockTimerCancellable()
        self.lastTimer = mockTimer
        
        // Add the new timer to the array
        self.timers.append(mockTimer)
        
        return mockTimer
    }
    
    /// A helper function to manually trigger the timer's action in a test.
    func fire() {
        scheduledAction?()
    }
    
    func reset() {
        scheduledInterval = nil
        scheduledRepeats = nil
        scheduledAction = nil
        scheduleCallCount = 0
        timers.removeAll()
        lastTimer = nil
    }
}

/// A mock cancellable object that our mock scheduler returns.
final class MockTimerCancellable: TimerCancellable {
    var isCancelled = false
    var cancelCallCount = 0
    var onCancel: (() -> Void)?
    
    func invalidate() {
        isCancelled = true
        cancelCallCount += 1
        onCancel?()
    }
}
