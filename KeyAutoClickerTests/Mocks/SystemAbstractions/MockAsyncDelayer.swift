//
//  MockAsyncDelayer.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/10/25.
//

import Foundation
@testable import KeyAutoClicker

/// A mock delayer that gives tests deterministic control over time.
/// Tests can reliably wait for sleeps to be requested, then resume them.
actor MockAsyncDelayer: AsyncDelayer {
    
    /// Stores the nanosecond values of all requested sleeps, in order.
    private(set) var sleepCalls: [UInt64] = []
    
    /// A queue of continuations from tasks that are "sleeping".
    private(set) var continuations: [CheckedContinuation<Void, Error>] = []
    
    /// Continuations from tests waiting for a certain number of sleeps.
    private var sleepWaiters: [(count: Int, continuation: CheckedContinuation<Void, Never>)] = []
    
    /// Called by the service under test. Pauses the task until resumed.
    func sleep(nanoseconds: UInt64) async throws {
        sleepCalls.append(nanoseconds)
        let currentCount = sleepCalls.count
        
        // Notify any test waiters that are now satisfied
        notifyWaiters(sleepCount: currentCount)
        
        // Pause this task until the test resumes it
        try await withCheckedThrowingContinuation { continuation in
            continuations.append(continuation)
        }
    }
    
    private func notifyWaiters(sleepCount: Int) {
        // Iterate in reverse so we can safely remove while iterating
        for index in sleepWaiters.indices.reversed() {
            if sleepCount >= sleepWaiters[index].count {
                let waiter = sleepWaiters.remove(at: index)
                waiter.continuation.resume()
            }
        }
    }
    
    // MARK: - Test Control Methods
    
    /// Waits until at least `count` sleeps have been requested.
    /// Use this instead of `Task.yield()` for reliable synchronization.
    func waitForSleeps(count: Int) async {
        if sleepCalls.count >= count {
            return
        }
        await withCheckedContinuation { continuation in
            sleepWaiters.append((count: count, continuation: continuation))
        }
    }
    
    /// Waits for a single new sleep to be requested (convenience method).
    func waitForNextSleep() async {
        let targetCount = sleepCalls.count + 1
        await waitForSleeps(count: targetCount)
    }
    
    /// Resumes the oldest sleeping task. Returns true if a task was resumed.
    @discardableResult
    func resumeNextSleep() -> Bool {
        guard !continuations.isEmpty else {
            return false
        }
        let continuation = continuations.removeFirst()
        continuation.resume()
        return true
    }
    
    /// Waits for a sleep to be requested, then resumes it.
    /// This is the most common pattern in tests.
    func waitAndResumeNextSleep() async {
        await waitForNextSleep()
        resumeNextSleep()
    }
    
    /// Resumes all currently sleeping tasks.
    func resumeAllSleeps() {
        let all = continuations
        continuations.removeAll()
        all.forEach { $0.resume() }
    }
    
    /// Resets all state. Call in setUp/tearDown.
    func reset() {
        sleepCalls.removeAll()
        
        // Cancel all sleeping tasks
        let allContinuations = continuations
        continuations.removeAll()
        allContinuations.forEach { $0.resume(throwing: CancellationError()) }
        
        // Resume any test waiters
        let allWaiters = sleepWaiters
        sleepWaiters.removeAll()
        allWaiters.forEach { $0.continuation.resume() }
    }
}
