//
//  MacroExecutorProtocol.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 10/31/25.
//

import Combine
import Foundation

protocol MacroExecutorServiceProtocol: AnyObject {
    var activeExecutionsPublisher: AnyPublisher<[UUID: Bool], Never> { get }
    func executeMacro(_ macro: Macro) async -> Task<Void, Never>?
    func stopMacro(_ macro: Macro)
    func stopAllMacros()
    func isActive(_ macro: Macro) -> Bool
}
