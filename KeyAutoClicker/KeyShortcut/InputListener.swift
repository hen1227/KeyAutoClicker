//
//  InputListener.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 5/18/25.
//

import AppKit

class InputListener {
    private var monitor: Any?
    private var localMonitor: Any?
    private var recordingMonitor: Any?
    private var shortcuts: [(KeyShortcut, () -> Void)] = []

    struct RecordedEvent {
        let event: NSEvent
        let timestamp: TimeInterval
    }

    private(set) var recordedEvents: [RecordedEvent] = []
    private var isRecording = false
    private var startRecordingKey: KeyShortcut?
    private var countdown: Int = 3
    private var onStartRecording: (() -> Void)?
    private var onStopRecording: (() -> Void)?
    private var countdownTimer: Timer?
    private var recordingStartTime: TimeInterval?

    static let eventTypesMask: NSEvent.EventTypeMask = [
        .keyDown, .keyUp,
        .leftMouseDown, .leftMouseUp,
        .rightMouseDown, .rightMouseUp,
        .mouseMoved, .leftMouseDragged, .swipe,
        .scrollWheel,
    ]
    
    // Couldn't figure out a good way to combine these lists smh
    static let eventTypesList: [NSEvent.EventType] = [
        .keyDown, .keyUp,
        .leftMouseDown, .leftMouseUp,
        .rightMouseDown, .rightMouseUp,
        .mouseMoved, .leftMouseDragged, .swipe,
        .scrollWheel,
    ]
    
    

    func register(shortcut: KeyShortcut, action: @escaping () -> Void) {
        shortcuts.append((shortcut, action))
    }

    func clear() {
        shortcuts.removeAll()
    }

    func start() {
        stop()
        monitor = NSEvent.addGlobalMonitorForEvents(matching: [.keyDown, .keyUp], handler: globalSearchAndDispatch)
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp], handler: localSearchAndDispatch)
    }

    func stop() {
        if let monitor = monitor {
            NSEvent.removeMonitor(monitor)
            self.monitor = nil
        }
        if let localMonitor = localMonitor {
            NSEvent.removeMonitor(localMonitor)
            self.localMonitor = nil
        }
    }

    func configureRecording(startKey: KeyShortcut, countdown: Int, onStart: @escaping () -> Void, onStop: @escaping () -> Void) {
        self.startRecordingKey = startKey
        self.countdown = countdown
        self.onStartRecording = onStart
        self.onStopRecording = onStop
    }

    private func localSearchAndDispatch(event: NSEvent) -> NSEvent {
        processEvent(event)
        return event
    }

    private func globalSearchAndDispatch(event: NSEvent) {
        processEvent(event)
    }

    private func processEvent(_ event: NSEvent) {
        if let startKey = startRecordingKey, startKey.matches(event: event), !isRecording {
            beginCountdown()
            return
        }

        if isRecording {
            record(event: event)
        }

        for (shortcut, action) in shortcuts {
            if shortcut.matches(event: event) {
                action()
            }
        }
    }

    private func beginCountdown() {
        var secondsLeft = countdown
        countdownTimer?.invalidate()
        countdownTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { timer in
            if secondsLeft == 0 {
                timer.invalidate()
                self.startRecording()
            } else {
                print("Recording starts in \(secondsLeft)...")
                secondsLeft -= 1
            }
        }
    }

    func startRecording() {
        recordedEvents.removeAll()
        isRecording = true

        recordingStartTime = ProcessInfo.processInfo.systemUptime
        onStartRecording?()

        recordingMonitor = NSEvent.addGlobalMonitorForEvents(matching: Self.eventTypesMask) { [weak self] event in
            self?.record(event: event)
        }
    }

    private func record(event: NSEvent) {
        guard isRecording, let start = recordingStartTime else { return }
        let timestamp = event.timestamp - start
        let recorded = RecordedEvent(event: event, timestamp: timestamp)
        recordedEvents.append(recorded)
    }

    func stopRecording() {
        guard isRecording else { return }
        isRecording = false
        countdownTimer?.invalidate()
        recordingStartTime = nil
        onStopRecording?()

        if let recordingMonitor = recordingMonitor {
            NSEvent.removeMonitor(recordingMonitor)
            self.recordingMonitor = nil
        }
    }
    
    
    func toSequenceAction() -> SequenceAction {
        let actions: [TimedInputAction] = recordedEvents.compactMap { recorded in
            let event = recorded.event
            let timestamp = recorded.timestamp
            let action: AnyMacroAction?

            switch event.type {
            case .keyDown, .keyUp:
                let key = KeyShortcut.from(event: event)
                let press = KeyPressAction(simulatedKey: .from(key), holdDuration: 10)
                action = AnyMacroAction(press)
                
            case .leftMouseDown, .leftMouseUp:
                action = AnyMacroAction(MouseClickAction(clickType: .left, holdDuration: 0))

            case .rightMouseDown, .rightMouseUp:
                action = AnyMacroAction(MouseClickAction(clickType: .right, holdDuration: 0))
                
            case .mouseMoved:
                let loc = event.locationInWindow
                action = AnyMacroAction(MouseMoveAction(x: Double(loc.x), y: Double(loc.y)))
                
            case .scrollWheel:
                action = AnyMacroAction(ScrollAction(dx: event.scrollingDeltaX, dy: event.scrollingDeltaY))
                
            default:
                action = nil
            }

            return action.map { TimedInputAction(timestamp: timestamp, action: $0) }
        }

        return SequenceAction(actions: actions)
    }
}
