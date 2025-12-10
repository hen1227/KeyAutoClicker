//
//  AnimationRunner.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 11/8/25.
//

import AppKit

/// Protocol for running animations
protocol AnimationRunner {
    func runAnimation(duration: TimeInterval, animations: @escaping () -> Void) async
}

/// Production implementation using NSAnimationContext
struct SystemAnimationRunner: AnimationRunner {
    
    // This is the required async function
    @MainActor
    func runAnimation(duration: TimeInterval, animations: @escaping () -> Void) async {
        
        // Use withCheckedContinuation to bridge the completion handler to async/await
        await withCheckedContinuation { continuation in
            NSAnimationContext.runAnimationGroup({ context in
                // Configure the animation context
                context.duration = duration
                context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                
                // Run the animations
                animations()
                
            }, completionHandler: {
                // When the animation is complete, resume the continuation.
                // This is what un-pauses the 'await' call.
                continuation.resume()
            })
        }
    }
}
