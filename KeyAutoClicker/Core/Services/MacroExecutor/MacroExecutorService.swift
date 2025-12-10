//
//  MacroExecutorService.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/18/25.
//

import AppKit
import Combine

// MARK: - Main Service

@MainActor
final class MacroExecutorService: ObservableObject, MacroExecutorServiceProtocol {
    
    // MARK: - Published State
    
    @Published private(set) var activeExecutions: [UUID: Bool] = [:]
    
    var activeExecutionsPublisher: AnyPublisher<[UUID: Bool], Never> {
        $activeExecutions.eraseToAnyPublisher()
    }
    
    // MARK: - Private Properties
    
    private var executionTasks: [UUID: Task<Void, Never>] = [:]
    
    // MARK: - Dependencies
    
    private let notificationService: NotificationServiceProtocol
    private let soundService: SoundServiceProtocol
    private let settingsService: SettingsServiceProtocol
    private let modifierMonitor: ModifierFlagMonitorProtocol
    private let permissionService: PermissionServiceProtocol
    private let eventService: EventPosterProtocol
    private let delayer: AsyncDelayer
    private let screenInfo: ScreenInfo
    private let mouseInfo: MouseInfoProvider
    private let randomNumberProvider: RandomNumberProvider
    
    // MARK: - Initialization
    
    init(
        notificationService: NotificationServiceProtocol,
        soundService: SoundServiceProtocol,
        settingsService: SettingsServiceProtocol,
        permissionService: PermissionServiceProtocol,
        modifierMonitor: ModifierFlagMonitorProtocol = SystemModifierFlagMonitor.shared,
        eventService: EventPosterProtocol = SystemEventPoster(),
        delayer: AsyncDelayer = SystemAsyncDelayer(),
        screenInfo: ScreenInfo = SystemScreenInfo(),
        mouseInfo: MouseInfoProvider = SystemMouseInfoProvider(),
        randomNumberProvider: RandomNumberProvider = SystemRandomNumberProvider()
    ) {
        self.notificationService = notificationService
        self.soundService = soundService
        self.settingsService = settingsService
        self.permissionService = permissionService
        self.modifierMonitor = modifierMonitor
        self.eventService = eventService
        self.delayer = delayer
        self.screenInfo = screenInfo
        self.mouseInfo = mouseInfo
        self.randomNumberProvider = randomNumberProvider
    }
    
    // MARK: - Public Interface
    
    @discardableResult // So your UI code doesn't need to use the return value
    func executeMacro(_ macro: Macro) async -> Task<Void, Never>? {
        // Toggle if already running
        if isActive(macro) {
            stopMacro(macro)
            return nil // We stopped a task, didn't start one
        }
        
        // Check permissions
        guard await permissionService.hasAccessibilityPermission() else {
            await permissionService.requestAccessibilityPermission()
            return nil // We failed to start
        }
                
        // Update state
        activeExecutions[macro.id] = true
        
        // Show start notification
        showStartNotification(for: macro)
        
        // Play start sound
        await soundService.playSound(named: macro.soundOnStart)
        
        // Create cancellable execution task
        let task = Task.detached { [weak self] in
//        let task = Task { @MainActor [weak self] in
            guard let self = self else { return }
            
            // Initial delay
            let initialDelayNanos = UInt64(macro.delay * 1_000_000)
            try? await self.delayer.sleep(nanoseconds: initialDelayNanos)
            
            // Check if still active after delay
            guard !Task.isCancelled else { return }
            
            // Perform the loop
            await self.performExecutionLoop(for: macro)
            
            // Clean up if not cancelled
            if !Task.isCancelled {
//                await MainActor.run {
                await self.cleanupMacroExecution(macro)
//                }
            }
        }
        
        executionTasks[macro.id] = task
        return task
    }
    
    func stopMacro(_ macro: Macro) {
        // Cancel the task
        executionTasks[macro.id]?.cancel()
        executionTasks[macro.id] = nil
        
        // Update state
        activeExecutions[macro.id] = false
        
        // Handle notifications
        Task {
            await notificationService.dismissPopup(id: macro.id)
            showStopNotification(for: macro)
        }
    }
    
    func stopAllMacros() {
        // Check if we have anything to stop
        let hadActiveMacros = !executionTasks.isEmpty
        
        // Cancel all tasks
        for task in executionTasks.values {
            task.cancel()
        }
        executionTasks.removeAll()
        
        // Clear active state
        activeExecutions.removeAll()
        
        // Dismiss all notifications
        Task {
            await notificationService.dismissAllPopups()
            
            if hadActiveMacros {
                notificationService.showPopup(
                    title: "Stopped All Macros",
                    subtitle: nil,
                    metadata: nil,
                    style: .warning,
                    duration: 1.5,
                    id: UUID()
                )
            }
        }
    }
    
    func isActive(_ macro: Macro) -> Bool {
        activeExecutions[macro.id] == true
    }
    
    // MARK: - Private Execution Methods
    
    private func cleanupMacroExecution(_ macro: Macro) {
        activeExecutions[macro.id] = false
        executionTasks[macro.id] = nil
        
        Task {
            await notificationService.dismissPopup(id: macro.id)
            showStopNotification(for: macro)
        }
    }
    
    private func performExecutionLoop(for macro: Macro) async {
        var iterationCount = 0
        let maxIterations = macro.repeatCount
        
        while isActive(macro) && !Task.isCancelled {
            // Check iteration limit
            if shouldStopIteration(currentCount: iterationCount, maxCount: maxIterations) {
                break
            }
            
            // Execute one iteration
            await executeIteration(macro: macro)
            
            iterationCount += 1
            
            // Wait before next iteration if needed
            if shouldContinueIterating(currentCount: iterationCount, maxCount: maxIterations) {
                await applyIterationDelay(macro: macro)
            }
        }
    }
    
    private func shouldStopIteration(currentCount: Int, maxCount: Int) -> Bool {
        maxCount != -1 && currentCount >= maxCount
    }
    
    private func shouldContinueIterating(currentCount: Int, maxCount: Int) -> Bool {
        maxCount == -1 || currentCount < maxCount
    }
    
    private func executeIteration(macro: Macro) async {
        // Play click sound
        await soundService.playSound(named: macro.soundOnClick)
        
        // Execute the action
        await executeAction(macro.action)
    }
    
    private func applyIterationDelay(macro: Macro) async {
        let delay = calculateDelay(baseDelay: macro.delay, randomize: macro.randomDelay, range: macro.randomDelayRange)
        let delayNanos = UInt64(delay * 1_000_000)
        try? await delayer.sleep(nanoseconds: delayNanos)
    }
    
    private func calculateDelay(baseDelay: Double, randomize: Bool, range: ClosedRange<Double>) -> Double {
        var delay = baseDelay
        if randomize {
            let multiplier = randomNumberProvider.random(in: range)
            delay *= multiplier
        }
        return delay
    }
    
    // MARK: - Action Execution
    
    private func executeAction(_ action: AnyMacroAction) async {
        switch action.base.type {
        case .mouseClick:
            await executeMouseClickAction(action.base as! MouseClickAction)
        case .keyPress:
            await executeKeyPressAction(action.base as! KeyPressAction)
        }
    }
    
    // MARK: - Mouse Actions
    
    private func executeMouseClickAction(_ action: MouseClickAction) async {
        let targetPos = calculateMousePosition(for: action)
        
        if action.isPartialClick {
            performMouseDown(type: action.clickType, at: targetPos)
        } else if action.isMouseUpOnly {
            performMouseUp(type: action.clickType, at: targetPos)
        } else {
            await performFullMouseClick(
                type: action.clickType,
                at: targetPos,
                clickCount: action.clickCount
            )
        }
    }
    
    private func calculateMousePosition(for action: MouseClickAction) -> CGPoint {
        if let exactPos = action.exactPosition {
            return exactPos
        }
        
        var targetPos = convertMouseLocationToScreenCoordinates()
        
        if action.moveMouse {
            targetPos = applyMouseMovement(to: targetPos, range: action.moveRange)
        }
        
        return targetPos
    }
    
    private func convertMouseLocationToScreenCoordinates() -> CGPoint {
        let mouseLocation = mouseInfo.currentMouseLocation()
        
        // Always use the primary screen for height inversion because the global
        // mouse coordinates (Quartz) are relative to the primary screen's bottom-left.
        // Using mainScreen() (focused screen) causes issues when screens have different heights.
        if let screen = screenInfo.primaryScreen() {
            return CGPoint(
                x: mouseLocation.x,
                y: screen.frame.height - mouseLocation.y
            )
        } else {
            return mouseLocation
        }
    }
    
    private func applyMouseMovement(to position: CGPoint, range: ClosedRange<Double>) -> CGPoint {
        let randX = randomNumberProvider.random(in: range)
        let randY = randomNumberProvider.random(in: range)
        return CGPoint(
            x: position.x + randX,
            y: position.y + randY
        )
    }
    
    private func performMouseDown(type: ClickType, at position: CGPoint) {
        let (button, eventType) = mouseButtonAndType(for: type, isDown: true)
        eventService.postMouseDown(
            at: position,
            button: button,
            eventType: eventType,
            clickState: 1,
            flags: modifierMonitor.currentFlags
        )
    }
    
    private func performMouseUp(type: ClickType, at position: CGPoint) {
        let (button, eventType) = mouseButtonAndType(for: type, isDown: false)
        eventService.postMouseUp(
            at: position,
            button: button,
            eventType: eventType,
            clickState: 1,
            flags: modifierMonitor.currentFlags
        )
    }
    
    private func performFullMouseClick(
        type: ClickType,
        at position: CGPoint,
        clickCount: Int
    ) async {
        for i in 0..<clickCount {
            await performSingleClick(
                type: type,
                at: position,
                clickState: i + 1,
                isLastClick: i == clickCount - 1
            )
            
            // Delay between clicks for multi-click
            if i < clickCount - 1 {
                await applyClickDelay()
            }
        }
    }
    
    private func performSingleClick(
        type: ClickType,
        at position: CGPoint,
        clickState: Int,
        isLastClick: Bool
    ) async {
        let (button, downType) = mouseButtonAndType(for: type, isDown: true)
        let (_, upType) = mouseButtonAndType(for: type, isDown: false)
        
        // Mouse down
        eventService.postMouseDown(
            at: position,
            button: button,
            eventType: downType,
            clickState: clickState,
            flags: modifierMonitor.currentFlags
        )
        

        
        // Mouse up
        eventService.postMouseUp(
            at: position,
            button: button,
            eventType: upType,
            clickState: clickState,
            flags: modifierMonitor.currentFlags
        )
    }
    
    private func applyClickDelay() async {
        let delayNanos: UInt64 = 50_000_000 // 50ms between clicks
        try? await delayer.sleep(nanoseconds: delayNanos)
    }
    
    private func mouseButtonAndType(for clickType: ClickType, isDown: Bool) -> (CGMouseButton, CGEventType) {
        switch clickType {
        case .left:
            return (.left, isDown ? .leftMouseDown : .leftMouseUp)
        case .right:
            return (.right, isDown ? .rightMouseDown : .rightMouseUp)
        case .middle:
            return (.center, isDown ? .otherMouseDown : .otherMouseUp)
        }
    }
    
    // MARK: - Keyboard Actions
    
    private func executeKeyPressAction(_ action: KeyPressAction) async {
        let shortcut = action.simulatedKey
        let modifiers = action.modifierFlags ?? shortcut.modifiers
        let flags = buildEventFlags(from: modifiers)
        
        // Key down
        eventService.postKeyDown(
            virtualKey: shortcut.keyCode,
            flags: flags
        )
        

        
        // Key up
        eventService.postKeyUp(
            virtualKey: shortcut.keyCode,
            flags: flags
        )
    }
    
    private func buildEventFlags(from modifiers: NSEvent.ModifierFlags) -> CGEventFlags {
            // Start with the currently held-down system keys
            var flags = modifierMonitor.currentFlags
            
            // Add the modifiers from the macro action itself
            if modifiers.contains(.command) { flags.insert(.maskCommand) }
            if modifiers.contains(.option) { flags.insert(.maskAlternate) }
            if modifiers.contains(.control) { flags.insert(.maskControl) }
            if modifiers.contains(.shift) { flags.insert(.maskShift) }
            
            return flags
        }
    
    // MARK: - Notification Management
    
    private func showStartNotification(for macro: Macro) {
        let metadata = buildNotificationMetadata(for: macro)
        
        switch macro.notificationPersistence {
        case .startAndEnd:
            notificationService.showPopup(
                title: "Started \(macro.name)",
                subtitle: macro.actionDescription,
                metadata: metadata,
                style: .success,
                duration: 1.5,
                id: macro.id
            )
            
        case .whileRunning:
            notificationService.showPopup(
                title: macro.name,
                subtitle: macro.actionDescription,
                metadata: metadata,
                style: .success,
                duration: 0, // Persistent
                id: macro.id
            )
            
        case .none:
            break
        }
    }
    
    private func showStopNotification(for macro: Macro) {
        guard macro.notificationPersistence == .startAndEnd else { return }
        
        let metadata = buildNotificationMetadata(for: macro)
        
        notificationService.showPopup(
            title: "Stopped \(macro.name)",
            subtitle: macro.actionDescription,
            metadata: metadata,
            style: .warning,
            duration: 1.5,
            id: UUID() // New ID for stop notification
        )
    }
    
    private func buildNotificationMetadata(for macro: Macro) -> NotificationMetadata {
        let stopKey = settingsService.settings.globalStopKey
        
        return NotificationMetadata(
            cps: formatCPS(delayMS: macro.delay),
            keybind: macro.keyShortcut.displayString,
            stopKeybind: stopKey,
            icon: macro.action.base.icon
        )
    }
}
