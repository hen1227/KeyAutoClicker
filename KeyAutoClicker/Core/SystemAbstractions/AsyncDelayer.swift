//
//  AsyncDelayer.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/10/25.
//


protocol AsyncDelayer {
    /// Suspends the current task for at least the given duration.
    func sleep(nanoseconds: UInt64) async throws

    /// Cooperatively suspends without adding wall-clock delay.
    func yieldExecution() async
}


/// Production implementation: Calls the real Task.sleep.
struct SystemAsyncDelayer: AsyncDelayer {
    func sleep(nanoseconds: UInt64) async throws {
        try await Task.sleep(nanoseconds: nanoseconds)
    }

    func yieldExecution() async {
        await Task.yield()
    }
}
