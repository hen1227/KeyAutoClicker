//
//  MockMouseInfoProvider.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/10/25.
//

@testable import KeyAutoClicker
import CoreGraphics

class MockMouseInfoProvider: MouseInfoProvider {
    var mouseLocation = CGPoint(x: 100, y: 200)
    
    func currentMouseLocation() -> CGPoint {
        return mouseLocation
    }
    
    func reset() {
        mouseLocation = CGPoint(x: 100, y: 200)
    }
}
