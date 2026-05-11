//
//  MonotonicClock.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/10/26.
//

import Foundation

/// A monotonic clock returning nanoseconds since an arbitrary fixed point.
/// Monotonic = never decreases (unlike `Date()` which can jump on NTP sync).
/// Used by the macro execution loop to schedule the next iteration's fire time.
protocol MonotonicClock {
    func now() -> UInt64
}

/// Production: `DispatchTime.now().uptimeNanoseconds` is `mach_absolute_time`
/// normalized to nanoseconds. Strictly monotonic and pauses during system sleep,
/// which matches `Task.sleep`'s behavior.
struct SystemMonotonicClock: MonotonicClock {
    func now() -> UInt64 {
        DispatchTime.now().uptimeNanoseconds
    }
}
