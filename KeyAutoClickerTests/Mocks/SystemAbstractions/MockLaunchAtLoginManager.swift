//
//  MockLaunchAtLoginManager.swift
//  KeyAutoClickerTests
//

@testable import KeyAutoClicker

final class MockLaunchAtLoginManager: LaunchAtLoginManaging {
    enum TestError: Error {
        case updateFailed
    }

    var requestedValues: [Bool] = []
    var shouldThrow = false

    func setEnabled(_ enabled: Bool) throws {
        requestedValues.append(enabled)
        if shouldThrow {
            throw TestError.updateFailed
        }
    }
}
