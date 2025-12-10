//
//  TimerScheduling.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/8/25.
//


import Foundation

/// A protocol for an object that can be cancelled (like a Timer).
protocol TimerCancellable {
    func invalidate()
}

/// A protocol that abstracts the scheduling of timers.
protocol TimerScheduling {
    /// Schedules a repeating action and returns a cancellable object.
    func schedule(interval: TimeInterval, repeats: Bool, action: @escaping () -> Void) -> TimerCancellable
}

/// Production implementation: Conform Timer to our cancellable protocol.
extension Timer: TimerCancellable {}

/// Production implementation: A scheduler that creates real Timers.
struct SystemTimerScheduler: TimerScheduling {
    func schedule(interval: TimeInterval, repeats: Bool, action: @escaping () -> Void) -> TimerCancellable {
        return Timer.scheduledTimer(withTimeInterval: interval, repeats: repeats) { _ in
            action()
        }
    }
}
