//
//  KeyAutoClickerTests.swift
//  KeyAutoClickerTests
//
//  Created by Henry Abrahamsen on 5/18/25.
//

import XCTest
@testable import KeyAutoClicker

final class KeyAutoClickerSmokeTests: XCTestCase {

    func testTestTargetLoads() {
        XCTAssertEqual(Macro.defaultMacro().name, "New Macro")
    }
}
