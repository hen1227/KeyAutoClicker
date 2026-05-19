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
    private(set) var isExecutionBlocked = false
    
    var activeExecutionsPublisher: AnyPublisher<[UUID: Bool], Never> {
        $activeExecutions.eraseToAnyPublisher()
    }
    
    // MARK: - Private Properties

    private var executionTasks: [UUID: Task<Void, Never>] = [:]
    private var edgeLimitTriggeredZones: [UUID: EdgeZone] = [:]
    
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
    private let clock: MonotonicClock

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
        randomNumberProvider: RandomNumberProvider = SystemRandomNumberProvider(),
        clock: MonotonicClock = SystemMonotonicClock()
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
        self.clock = clock
    }
    
    // MARK: - Public Interface
    
    @discardableResult // So your UI code doesn't need to use the return value
    func executeMacro(_ macro: Macro) async -> Task<Void, Never>? {
        guard !isExecutionBlocked else {
            return nil
        }

        // Toggle if already running
        if isActive(macro) {
            stopMacro(macro)
            return nil // We stopped a task, didn't start one
        }

        guard macro.isEnabled else {
            showInvalidMacroNotification(for: macro, reason: "This macro is disabled.")
            return nil
        }

        guard macro.isValid else {
            showInvalidMacroNotification(for: macro, reason: "Finish configuring this macro before running it.")
            return nil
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
            let initialDelayNanos = await self.nanoseconds(fromMilliseconds: macro.delay)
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
        edgeLimitTriggeredZones[macro.id] = nil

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
        edgeLimitTriggeredZones.removeAll()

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

    func setExecutionBlocked(_ blocked: Bool) {
        isExecutionBlocked = blocked

        if blocked {
            stopAllMacros()
        }
    }
    
    // MARK: - Private Execution Methods
    
    private func cleanupMacroExecution(_ macro: Macro) {
        activeExecutions[macro.id] = false
        executionTasks[macro.id] = nil
        let triggeredZone = edgeLimitTriggeredZones.removeValue(forKey: macro.id)

        Task {
            await notificationService.dismissPopup(id: macro.id)
            if let zone = triggeredZone {
                showEdgeLimitNotification(for: macro, zone: zone)
            } else {
                showStopNotification(for: macro)
            }
        }
    }
    
    private func performExecutionLoop(for macro: Macro) async {
        var iterationCount = 0
        let maxIterations = macro.repeatCount

        // Target-time scheduling: `nextFireTime` is the monotonic-clock value at
        // which the *next* iteration should start. After running an iteration we
        // sleep until that target, absorbing per-iteration overhead (sound,
        // CGEvent posting, actor hops) so configured CPS matches real CPS.
        var nextFireTime = clock.now()

        while isActive(macro) && !Task.isCancelled {
            // Check iteration limit
            if shouldStopIteration(currentCount: iterationCount, maxCount: maxIterations) {
                break
            }

            // Edge-limit failsafe: stop before the next click if the cursor is
            // within threshold of an enabled zone.
            if let zone = checkEdgeLimitViolation(for: macro) {
                edgeLimitTriggeredZones[macro.id] = zone
                break
            }

            // Execute one iteration
            await executeIteration(macro: macro)
            guard isActive(macro), !Task.isCancelled else {
                break
            }

            iterationCount += 1

            // Wait until the next scheduled fire time, if there's a next iteration.
            if shouldContinueIterating(currentCount: iterationCount, maxCount: maxIterations) {
                let periodMs = calculateDelay(
                    baseDelay: macro.delay,
                    randomize: macro.randomDelay,
                    range: macro.randomDelayRange
                )
                let periodNanos = nanoseconds(fromMilliseconds: periodMs)
                nextFireTime &+= periodNanos

                let nowNanos = clock.now()
                if nowNanos >= nextFireTime {
                    // Iteration overhead exceeded the target period. Re-anchor
                    // to "now" so we don't unleash a burst trying to catch up;
                    // sleep(0) preserves the per-iteration cancellation check.
                    nextFireTime = nowNanos
                    try? await delayer.sleep(nanoseconds: 0)
                } else {
                    try? await delayer.sleep(nanoseconds: nextFireTime - nowNanos)
                }
            }
        }
    }

    private func checkEdgeLimitViolation(for macro: Macro) -> EdgeZone? {
        guard macro.edgeLimits.isEnabled else { return nil }
        let location = mouseInfo.currentMouseLocation()
        guard let screen = screenInfo.screen(containing: location) else { return nil }
        if case .violated(let zone) = EdgeProximityChecker.check(
            mouseLocation: location,
            screenFrame: screen.frame,
            limits: macro.edgeLimits
        ) {
            return zone
        }
        return nil
    }
    
    private func shouldStopIteration(currentCount: Int, maxCount: Int) -> Bool {
        maxCount != -1 && currentCount >= maxCount
    }
    
    private func shouldContinueIterating(currentCount: Int, maxCount: Int) -> Bool {
        maxCount == -1 || currentCount < maxCount
    }
    
    private func executeIteration(macro: Macro) async {
        // Text input deliberately has no per-action sound — typing fast enough
        // for the audio to be useful starves the audio engine, and a single
        // bleep before a long string isn't meaningful. Start/stop sounds still
        // apply via the outer execution lifecycle.
        if macro.action.base.type != .textInput {
            await soundService.playSound(named: macro.soundOnClick)
        }

        await executeAction(macro.action)
    }
    
    private func calculateDelay(baseDelay: Double, randomize: Bool, range: ClosedRange<Double>) -> Double {
        var delay = baseDelay
        if randomize {
            let multiplier = randomNumberProvider.random(in: range)
            delay *= multiplier
        }
        return delay
    }

    private func nanoseconds(fromMilliseconds milliseconds: Double) -> UInt64 {
        guard milliseconds.isFinite, milliseconds > 0 else { return 0 }

        let nanos = milliseconds * 1_000_000
        if nanos >= Double(UInt64.max) {
            return UInt64.max
        }
        return UInt64(nanos)
    }
    
    // MARK: - Action Execution
    
    private func executeAction(_ action: AnyMacroAction) async {
        switch action.base.type {
        case .mouseClick:
            await executeMouseClickAction(action.base as! MouseClickAction)
        case .keyPress:
            await executeKeyPressAction(action.base as! KeyPressAction)
        case .textInput:
            await executeTextInputAction(action.base as! TextInputAction)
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
        guard !shortcut.isNever else { return }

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

    // MARK: - Text Input

    /// Virtual key codes for characters that target apps expect to receive as
    /// real key events (Return creates a newline, Tab moves focus, etc.) rather
    /// than as a literal unicode character — `CGEventKeyboardSetUnicodeString`
    /// of "\n" inserts the LF code point in some text fields but doesn't trigger
    /// newline behavior in others.
    private static let returnKeyCode: CGKeyCode = 36
    private static let tabKeyCode: CGKeyCode = 48

    private func executeTextInputAction(_ action: TextInputAction) async {
        guard !action.text.isEmpty else { return }

        // Text input always injects with zero modifiers. `keyboardSetUnicodeString`
        // delivers as text content and ignores the flag mask anyway, so honoring
        // currently-held modifiers would (a) do nothing observable and (b) only
        // hurt the Return/Tab key paths where flags *are* honored — typing a
        // newline while ⌘ is held would fire ⌘-Return in the target app.
        let flags: CGEventFlags = []
        let delayNanos = nanoseconds(fromMilliseconds: action.perCharacterDelay * 1000)

        var currentIndex = action.text.startIndex
        while currentIndex < action.text.endIndex {
            if Task.isCancelled { return }

            let character = action.text[currentIndex]
            switch character {
            case "\n":
                eventService.postKeyDown(virtualKey: Self.returnKeyCode, flags: flags)
                eventService.postKeyUp(virtualKey: Self.returnKeyCode, flags: flags)
            case "\t":
                eventService.postKeyDown(virtualKey: Self.tabKeyCode, flags: flags)
                eventService.postKeyUp(virtualKey: Self.tabKeyCode, flags: flags)
            default:
                eventService.postUnicodeString(String(character), flags: flags)
            }

            currentIndex = action.text.index(after: currentIndex)
            guard currentIndex < action.text.endIndex else {
                return
            }

            if delayNanos > 0 {
                try? await delayer.sleep(nanoseconds: delayNanos)
            } else {
                await delayer.yieldExecution()
            }
        }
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

    private func showEdgeLimitNotification(for macro: Macro, zone: EdgeZone) {
        // Edge-limit stops are a safety event — always notify, regardless of
        // the macro's notificationPersistence preference.
        let metadata = buildNotificationMetadata(for: macro)

        notificationService.showPopup(
            title: "Stopped \(macro.name)",
            subtitle: "Cursor reached \(zone.displayName)",
            metadata: metadata,
            style: .warning,
            duration: 2.0,
            id: UUID()
        )
    }

    private func showInvalidMacroNotification(for macro: Macro, reason: String) {
        let displayName = macro.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "macro"
            : macro.name

        notificationService.showPopup(
            title: "Can't Run \(displayName)",
            subtitle: reason,
            metadata: NotificationMetadata(icon: "exclamationmark.triangle.fill"),
            style: .warning,
            duration: 2.0,
            id: UUID()
        )
    }
    
    private func buildNotificationMetadata(for macro: Macro) -> NotificationMetadata {
        let stopKey = settingsService.settings.globalStopKey
        
        return NotificationMetadata(
            cps: formatCPS(delayMS: macro.delay),
            keybind: macro.keyShortcut.displayString,
            stopKeybind: stopKey,
            icon: macro.action.base.icon,
            emoji: macro.emoji.isEmpty ? nil : macro.emoji
        )
    }
}
