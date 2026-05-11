//
//  MockMonotonicClock.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/10/26.
//

import Foundation
@testable import KeyAutoClicker

/// A controllable monotonic clock for deterministic timing tests.
/// Production `now()` is sync; using `NSLock` (not actor) so the executor's
/// hot loop doesn't need to `await` clock reads.
final class MockMonotonicClock: MonotonicClock, @unchecked Sendable {
    private let lock = NSLock()
    private var currentNanos: UInt64

    init(startNanos: UInt64 = 1_000_000_000) {
        self.currentNanos = startNanos
    }

    func now() -> UInt64 {
        lock.lock(); defer { lock.unlock() }
        return currentNanos
    }

    func advance(byMilliseconds ms: Double) {
        lock.lock(); defer { lock.unlock() }
        currentNanos &+= UInt64(ms * 1_000_000)
    }

    func advance(byNanos nanos: UInt64) {
        lock.lock(); defer { lock.unlock() }
        currentNanos &+= nanos
    }

    func reset(to nanos: UInt64 = 1_000_000_000) {
        lock.lock(); defer { lock.unlock() }
        currentNanos = nanos
    }
}
