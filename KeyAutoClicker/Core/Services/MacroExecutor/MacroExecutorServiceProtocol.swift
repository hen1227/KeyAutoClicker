//
//  MacroExecutorProtocol.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 10/31/25.
//

import Combine
import Foundation

@MainActor
protocol MacroExecutorServiceProtocol: AnyObject {
    var activeExecutionsPublisher: AnyPublisher<[UUID: Bool], Never> { get }
    var isExecutionBlocked: Bool { get }
    func executeMacro(_ macro: Macro) async -> Task<Void, Never>?
    func stopMacro(_ macro: Macro)
    func stopAllMacros()
    func isActive(_ macro: Macro) -> Bool
    func setExecutionBlocked(_ blocked: Bool)
    func acquireExecutionBlock() -> UUID
    func releaseExecutionBlock(_ token: UUID)
}
