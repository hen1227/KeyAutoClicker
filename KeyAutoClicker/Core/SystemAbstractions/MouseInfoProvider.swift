//
//  MouseInfoProvider.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/10/25.
//

import Foundation
import AppKit

protocol MouseInfoProvider {
    /// Returns the current location of the mouse pointer.
    func currentMouseLocation() -> CGPoint
}

/// Production implementation: Returns the real mouse location.
struct SystemMouseInfoProvider: MouseInfoProvider {
    func currentMouseLocation() -> CGPoint {
        return NSEvent.mouseLocation
    }
}
