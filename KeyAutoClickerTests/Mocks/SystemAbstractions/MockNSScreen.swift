//
//  MockNSScreen.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/10/25.
//

import Foundation
import AppKit

class MockNSScreen: NSScreen {
    private let mockFrame: NSRect
    
    init(frame: NSRect) {
        self.mockFrame = frame
        super.init()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override var frame: NSRect {
        return mockFrame
    }
}
