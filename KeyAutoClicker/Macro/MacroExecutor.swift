//
//  MacroExecutor.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/18/25.
//

import AppKit
import SwiftUI

// Add this class to handle the actual execution of macros
class MacroExecutor {
    static let shared = MacroExecutor()

    private init() {}

    // MARK: - Mouse Click Execution
    func executeMouseClick(
        action: MouseClickAction,
        completion: @escaping () -> Void
    ) {
        // Get current mouse position
        let currentPos = NSEvent.mouseLocation
        var targetPos = currentPos

        // Apply random movement if enabled
        if action.moveMouse {
            let randX = Double.random(in: action.moveRange)
            let randY = Double.random(in: action.moveRange)
            targetPos = NSPoint(
                x: currentPos.x + randX,
                y: currentPos.y + (action.flipY ? -randY : randY)
            )
        }
        
        guard let screen = NSScreen.screens.first else { return }
        // Get the current mouse position
        if !action.flipY {
            targetPos.y = screen.frame.height - targetPos.y
        }
        

        // Move mouse to position
        moveMouseToPosition(targetPos)

        // Perform the click
        switch action.clickType {
        case .left:
            leftMouseClick(at: targetPos, holdDuration: action.holdDuration)
        case .right:
            rightMouseClick(at: targetPos, holdDuration: action.holdDuration)
        }
        
        completion()
    }

    private func moveMouseToPosition(_ position: NSPoint) {
        let moveEvent = CGEvent(
            mouseEventSource: nil,
            mouseType: .mouseMoved,
            mouseCursorPosition: position,
            mouseButton: .left
        )
        moveEvent?.post(tap: .cghidEventTap)
    }

    private func mouseClick(
        button: CGMouseButton,
        downType: CGEventType,
        upType: CGEventType,
        at position: NSPoint,
        holdDuration: Double // ms
    ) {
        
        let mouseDown = CGEvent(
            mouseEventSource: nil,
            mouseType: downType,
            mouseCursorPosition: position,
            mouseButton: button
        )
        mouseDown?.post(tap: .cghidEventTap)

        let postMouseUp = {
            let mouseUp = CGEvent(
                mouseEventSource: nil,
                mouseType: upType,
                mouseCursorPosition: position,
                mouseButton: button
            )
            mouseUp?.post(tap: .cghidEventTap)
        }

        if holdDuration > 0 {
            DispatchQueue.main.asyncAfter(deadline: .now() + (holdDuration / 1000)) {
                postMouseUp()
            }
        } else {
            postMouseUp()
        }
    }

    private func leftMouseClick(
        at position: NSPoint,
        holdDuration: TimeInterval
    ) {
        mouseClick(
            button: .left,
            downType: .leftMouseDown,
            upType: .leftMouseUp,
            at: position,
            holdDuration: holdDuration
        )
    }

    private func rightMouseClick(
        at position: NSPoint,
        holdDuration: TimeInterval
    ) {
        
        mouseClick(
            button: .right,
            downType: .rightMouseDown,
            upType: .rightMouseUp,
            at: position,
            holdDuration: holdDuration
        )
    }

    // MARK: - Key Press Execution
    func executeKeyPress(
        action: KeyPressAction,
        completion: @escaping () -> Void
    ) {
        let shortcut = action.simulatedKey.asKeyShortcut

        pressKey(
            keyCode: shortcut.keyCode,
            modifiers: shortcut.modCode,
            holdDuration: action.holdDuration
        )
        
        completion()
    }


    private func pressKey(
        keyCode: UInt16,
        modifiers: NSEvent.ModifierFlags,
        holdDuration: Double // ms
    ) {
        var cgFlags = CGEventFlags()

        // Convert NSEvent modifier flags to CGEventFlags
        if modifiers.contains(.command) { cgFlags.insert(.maskCommand) }
        if modifiers.contains(.option) { cgFlags.insert(.maskAlternate) }
        if modifiers.contains(.control) { cgFlags.insert(.maskControl) }
        if modifiers.contains(.shift) { cgFlags.insert(.maskShift) }

        // Key down event
        let keyDownEvent = CGEvent(
            keyboardEventSource: nil,
            virtualKey: keyCode,
            keyDown: true
        )
        keyDownEvent?.flags = cgFlags
        keyDownEvent?.post(tap: .cghidEventTap)

        // Wait for hold duration
        if holdDuration > 0 {
            DispatchQueue.main.asyncAfter(deadline: .now() + (holdDuration / 1000)) {
                // Key up event
                let keyUpEvent = CGEvent(
                    keyboardEventSource: nil,
                    virtualKey: keyCode,
                    keyDown: false
                )
                keyUpEvent?.flags = cgFlags
                keyUpEvent?.post(tap: .cghidEventTap)
            }
        } else {
            // Immediate key up
            let keyUpEvent = CGEvent(
                keyboardEventSource: nil,
                virtualKey: keyCode,
                keyDown: false
            )
            keyUpEvent?.flags = cgFlags
            keyUpEvent?.post(tap: .cghidEventTap)
        }
    }
    
    // MARK: - Mouse Move Execution
    func executeMouseMove(
        action: MouseMoveAction,
        completion: @escaping () -> Void
    ) {
        let position = CGPoint(x: action.x, y: action.y)
        let moveEvent = CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: position, mouseButton: .left)
        moveEvent?.post(tap: .cghidEventTap)
        completion()
    }

    // MARK: - Scroll Execution
    func executeScroll(
        action: ScrollAction,
        completion: @escaping () -> Void
    ) {
        let scrollEvent = CGEvent(scrollWheelEvent2Source: nil,
                                  units: .pixel,
                                  wheelCount: 2,
                                  wheel1: Int32(action.dy),
                                  wheel2: Int32(action.dx),
                                  wheel3: 0)
        scrollEvent?.post(tap: .cghidEventTap)
        completion()
    }

    // MARK: - Sequence Execution
    func executeSequence(
        action: SequenceAction,
        completion: @escaping () -> Void
    ) {
        // Make sure we have actions to execute
        guard !action.actions.isEmpty else {
            completion()
            return
        }

        executeActions(actions: action.actions, speed: action.playbackSpeed) {
            completion()
        }
    }

    private func executeActions(
        actions: [TimedInputAction],
        speed: Double,
        completion: @escaping () -> Void
    ) {
        // Sort actions by timestamp
        let sortedActions = actions.sorted { $0.timestamp < $1.timestamp }

        // Execute each action with the appropriate delay
        var lastTimestamp: TimeInterval = 0
        var accumulatedDelay: TimeInterval = 0

        for (index, timedAction) in sortedActions.enumerated() {
            // Calculate delay since last action and accumulate it
            let stepDelay = (timedAction.timestamp - lastTimestamp) / speed
            accumulatedDelay += stepDelay
            lastTimestamp = timedAction.timestamp

            DispatchQueue.main.asyncAfter(deadline: .now() + accumulatedDelay) {
                // Execute the individual action
                self.executeAction(timedAction.action) {
                    // If this is the last action, call completion
                    if index == sortedActions.count - 1 {
                        completion()
                    }
                }
            }
        }

        // If there are no actions, call completion immediately
        if sortedActions.isEmpty {
            completion()
        }
    }

    // Runs a single action
    func executeAction(
        _ action: AnyMacroAction,
        completion: @escaping () -> Void
    ) {
        switch action.base.type {
        case .mouseClick:
            let mouseAction = action.base as! MouseClickAction
            executeMouseClick(action: mouseAction, completion: completion)
            
        case .keyPress:
            let keyAction = action.base as! KeyPressAction
            executeKeyPress(action: keyAction, completion: completion)
            
        case .sequence:
            let sequence = action.base as! SequenceAction
            self.executeSequence(action: sequence, completion: completion)
            
        case .mouseMove:
            let moveAction = action.base as! MouseMoveAction
            executeMouseMove(action: moveAction, completion: completion)

        case .scroll:
            let scrollAction = action.base as! ScrollAction
            executeScroll(action: scrollAction, completion: completion)
        }
    }
}

extension MacroExecutor {
    func performLoop(
        macroID: UUID,
        count: Int,
        delay: TimeInterval,
        randomDelay: Bool,
        randomDelayRange: ClosedRange<Double> = 1...1,
        task: @escaping (@escaping () -> Void) -> Void,
        completion: @escaping () -> Void
    ) {
        
        func loop(current: Int = 0) {
            guard
                AppStateViewModel.shared.activeStatus[macroID.uuidString] == true
            else {
                print("Loop cancelled")
                completion()
                return
            }

            task {
                if count == -1 || current + 1 < count {
                    var actualDelay = delay
                    if randomDelay {
                        let multiplier = Double.random(in: randomDelayRange)
                        actualDelay *= multiplier
                    }
                    
                    DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                        loop(current: current + 1)
                    }
                } else {
                    completion()
                }
            }
        }

        loop()
    }
}

// Add the execution methods to AppStateViewModel
extension AppStateViewModel {
    func executeMacro(_ macro: Macro) {
        if activeStatus[macro.id.uuidString] == true {
            stopMacro(macro)
            return
        }
        
        // Start popup (if startAndEnd)
        if macro.notificationPersistence == .startAndEnd {
            NotificationManager.shared.showPopup(
                title: "Started \(macro.name)",
                subtitle: macro.actionDescription,
                cps: formatCPS(delayMS: macro.delay),
                keybindString: macro.keyShortcut.asKeyShortcut.stringValue(),
                icon: macro.action.base.icon,
                duration: 1.5,
                id: macro.id
            )
        }

        // Persistent popup (whileRunning)
        if macro.notificationPersistence == .whileRunning {
            NotificationManager.shared.showPopup(
                title: macro.name,
                subtitle: macro.actionDescription,
                cps: formatCPS(delayMS: macro.delay),
                keybindString: macro.keyShortcut.asKeyShortcut.stringValue(),
                icon: macro.action.base.icon,
                duration: nil,
                id: macro.id
            )
        }
        
        
        // Play sound if enabled
        AppStateViewModel.shared.playSound(named: macro.soundOnStart)

        
        guard hasAccessibilityPermission else {
            let alert = NSAlert()
            alert.messageText = "Accessibility Permission Needed"
            alert.informativeText = "Please enable accessibility permissions in System Settings → Privacy & Security → Accessibility to run this macro."
            alert.addButton(withTitle: "Open Settings")
            alert.addButton(withTitle: "Cancel")

            if alert.runModal() == .alertFirstButtonReturn {
                let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
                NSWorkspace.shared.open(url)
            }

            return
        }

        // Update active status
        activeStatus[macro.id.uuidString] = true


        // Calculate actual delay with randomization if enabled


        // Perform the action based on type
//        MacroExecutor.shared.executeAction(macro.action) {
//            self.activeStatus[macro.id.uuidString] = false
//        }
        
        
        DispatchQueue.main.asyncAfter(deadline: .now() + macro.delay/1000) {
            MacroExecutor.shared.performLoop(
                macroID: macro.id,
                count: macro.repeatCount,
                delay: macro.delay / 1000.0,
                randomDelay: macro.randomDelay,
                randomDelayRange: macro.randomDelayRange
            ) { next in
                
                // Play sound if enabled
                AppStateViewModel.shared.playSound(named: macro.soundOnClick)
                
                MacroExecutor.shared.executeAction(macro.action, completion: next)
            } completion: {
                self.activeStatus[macro.id.uuidString] = false
                
                // Dismiss persistent popup
                NotificationManager.shared.dismissPopup(id: macro.id)
                
            }
        }
    }

    func stopMacro(_ macro: Macro) {
        activeStatus[macro.id.uuidString] = false

        // Dismiss persistent if whileRunning
//        if macro.notificationPersistence == .whileRunning {
        NotificationManager.shared.dismissPopup(id: macro.id)
//        }
        
        // Show stopped popup if startAndEnd
        if macro.notificationPersistence == .startAndEnd {
            NotificationManager.shared.showPopup(
                title: "Stopped \(macro.name)",
                subtitle: macro.actionDescription,
                cps: formatCPS(delayMS: macro.delay),
                keybindString: macro.keyShortcut.asKeyShortcut.stringValue(),
                icon: macro.action.base.icon,
                duration: 1.5,
                id: UUID()
            )
        }
    }
}
