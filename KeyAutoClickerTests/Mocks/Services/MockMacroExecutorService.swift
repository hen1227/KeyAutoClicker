//
//  MockMacroExecutorService.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/7/25.
//

@testable import KeyAutoClicker
import Combine
import Foundation

@MainActor
final class MockMacroExecutorService: MacroExecutorServiceProtocol {
    
    // MARK: - Protocol Conformance
    
    let activeExecutionsSubject = CurrentValueSubject<[UUID: Bool], Never>([:])
    
    var activeExecutionsPublisher: AnyPublisher<[UUID: Bool], Never> {
        activeExecutionsSubject.eraseToAnyPublisher()
    }

    private var isManuallyExecutionBlocked = false
    private var executionBlockTokens: Set<UUID> = []
    var isExecutionBlocked: Bool {
        isManuallyExecutionBlocked || !executionBlockTokens.isEmpty
    }
    
    // MARK: - Test Spy Properties
    
    var executeMacroCallCount = 0
    var stopMacroCallCount = 0
    var stopAllMacrosCallCount = 0
    var setExecutionBlockedCallCount = 0
    
    var lastExecutedMacro: Macro?
    var lastStoppedMacro: Macro?
    
    /// By default, it returns a simple, completed Task to mimic a successful run.
    var executeMacroReturnValue: Task<Void, Never>? = Task {}
    
    // MARK: - Protocol Methods
    
    @discardableResult
    func executeMacro(_ macro: Macro) async -> Task<Void, Never>? {
        guard !isExecutionBlocked else {
            return nil
        }

        executeMacroCallCount += 1
        lastExecutedMacro = macro
        
        var current = activeExecutionsSubject.value
        current[macro.id] = true
        activeExecutionsSubject.send(current)
        
        return executeMacroReturnValue
    }
    
    func stopMacro(_ macro: Macro) {
        stopMacroCallCount += 1
        lastStoppedMacro = macro
        
        var current = activeExecutionsSubject.value
        current[macro.id] = false
        activeExecutionsSubject.send(current)
    }
    
    func stopAllMacros() {
        stopAllMacrosCallCount += 1
        activeExecutionsSubject.send([:])
    }
    
    func isActive(_ macro: Macro) -> Bool {
        // Reads from the subject's value to mirror the real service's logic
        return activeExecutionsSubject.value[macro.id] == true
    }

    func setExecutionBlocked(_ blocked: Bool) {
        setExecutionBlockedCallCount += 1
        isManuallyExecutionBlocked = blocked

        if blocked {
            stopAllMacros()
        }
    }

    func acquireExecutionBlock() -> UUID {
        let token = UUID()
        executionBlockTokens.insert(token)
        stopAllMacros()
        return token
    }

    func releaseExecutionBlock(_ token: UUID) {
        executionBlockTokens.remove(token)
    }
    
    // MARK: - Test Helper
    
    /// Resets all call counts, recorded arguments, and state.
    func reset() {
        activeExecutionsSubject.send([:])
        executeMacroCallCount = 0
        stopMacroCallCount = 0
        stopAllMacrosCallCount = 0
        setExecutionBlockedCallCount = 0
        lastExecutedMacro = nil
        lastStoppedMacro = nil
        executeMacroReturnValue = Task {}
        isManuallyExecutionBlocked = false
        executionBlockTokens.removeAll()
    }
}
