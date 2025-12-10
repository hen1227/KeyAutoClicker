//
//  MockAnimationRunner.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/8/25.
//

@testable import KeyAutoClicker
import Foundation

final class MockAnimationRunner: AnimationRunner {
    var runAnimationCallCount = 0
    var lastDuration: TimeInterval?
    var lastAnimations: (() -> Void)?
    
    // Control whether to run animations immediately
    var runAnimationsImmediately = true
    
    // Implement the async protocol function
    func runAnimation(
        duration: TimeInterval,
        animations: @escaping () -> Void
    ) async {
        runAnimationCallCount += 1
        lastDuration = duration
        lastAnimations = animations
        
        if runAnimationsImmediately {
            animations()
        }
    }
}
