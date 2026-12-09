//
//  MockAsyncDelayer.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/10/25.
//

import Foundation
@testable import KeyAutoClicker

/// A mock delayer that gives tests deterministic control over time.
/// Tests can reliably wait for sleeps or cooperative yields, then resume them.
actor MockAsyncDelayer: AsyncDelayer {
    
    /// Stores the nanosecond values of all requested sleeps, in order.
    private(set) var sleepCalls: [UInt64] = []

    /// Number of cooperative yields requested.
    private(set) var yieldCallCount = 0
    
    /// A queue of continuations from tasks that are "sleeping".
    private(set) var continuations: [CheckedContinuation<Void, Error>] = []

    /// A queue of continuations from tasks that are cooperatively yielding.
    private(set) var yieldContinuations: [CheckedContinuation<Void, Never>] = []
    
    /// Continuations from tests waiting for a certain number of sleeps.
    private var sleepWaiters: [(count: Int, continuation: CheckedContinuation<Void, Never>)] = []

    /// Continuations from tests waiting for a certain number of yields.
    private var yieldWaiters: [(count: Int, continuation: CheckedContinuation<Void, Never>)] = []
    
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

    /// Called by the service under test. Pauses until resumed so tests can
    /// observe and act on cooperative cancellation points deterministically.
    func yieldExecution() async {
        yieldCallCount += 1
        let currentCount = yieldCallCount

        notifyYieldWaiters(yieldCount: currentCount)

        await withCheckedContinuation { continuation in
            yieldContinuations.append(continuation)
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

    private func notifyYieldWaiters(yieldCount: Int) {
        // Iterate in reverse so we can safely remove while iterating
        for index in yieldWaiters.indices.reversed() {
            if yieldCount >= yieldWaiters[index].count {
                let waiter = yieldWaiters.remove(at: index)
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

    /// Waits until at least `count` cooperative yields have been requested.
    func waitForYields(count: Int) async {
        if yieldCallCount >= count {
            return
        }
        await withCheckedContinuation { continuation in
            yieldWaiters.append((count: count, continuation: continuation))
        }
    }

    /// Waits for a single new cooperative yield to be requested.
    func waitForNextYield() async {
        let targetCount = yieldCallCount + 1
        await waitForYields(count: targetCount)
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

    /// Fails the oldest sleeping task. Useful for verifying cleanup paths that
    /// must run even when the underlying timing primitive throws.
    @discardableResult
    func failNextSleep() -> Bool {
        guard !continuations.isEmpty else {
            return false
        }
        let continuation = continuations.removeFirst()
        continuation.resume(throwing: CancellationError())
        return true
    }
    
    /// Waits for a sleep to be requested, then resumes it.
    /// This is the most common pattern in tests.
    func waitAndResumeNextSleep() async {
        await waitForNextSleep()
        resumeNextSleep()
    }

    /// Resumes the oldest cooperatively yielding task.
    @discardableResult
    func resumeNextYield() -> Bool {
        guard !yieldContinuations.isEmpty else {
            return false
        }
        let continuation = yieldContinuations.removeFirst()
        continuation.resume()
        return true
    }

    /// Waits for a cooperative yield to be requested, then resumes it.
    func waitAndResumeNextYield() async {
        await waitForNextYield()
        resumeNextYield()
    }
    
    /// Resumes all currently sleeping tasks.
    func resumeAllSleeps() {
        let all = continuations
        continuations.removeAll()
        all.forEach { $0.resume() }
    }

    /// Resumes all currently yielding tasks.
    func resumeAllYields() {
        let all = yieldContinuations
        yieldContinuations.removeAll()
        all.forEach { $0.resume() }
    }
    
    /// Resets all state. Call in setUp/tearDown.
    func reset() {
        sleepCalls.removeAll()
        yieldCallCount = 0
        
        // Cancel all sleeping tasks
        let allContinuations = continuations
        continuations.removeAll()
        allContinuations.forEach { $0.resume(throwing: CancellationError()) }

        // Resume all cooperative yields
        let allYieldContinuations = yieldContinuations
        yieldContinuations.removeAll()
        allYieldContinuations.forEach { $0.resume() }
        
        // Resume any test waiters
        let allWaiters = sleepWaiters
        sleepWaiters.removeAll()
        allWaiters.forEach { $0.continuation.resume() }

        let allYieldWaiters = yieldWaiters
        yieldWaiters.removeAll()
        allYieldWaiters.forEach { $0.continuation.resume() }
    }
}
