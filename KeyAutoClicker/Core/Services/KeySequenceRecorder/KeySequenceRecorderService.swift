//
//  KeySequenceRecorderService.swift
//  KeyAutoClicker
//

import AppKit
import Combine

final class KeySequenceRecorderService: KeySequenceRecorderServiceProtocol {
    @Published private(set) var mode: KeySequenceRecorderMode = .idle
    @Published private var capturedSteps: [SequenceStep] = []

    var modePublisher: AnyPublisher<KeySequenceRecorderMode, Never> {
        $mode.eraseToAnyPublisher()
    }

    var capturedStepsPublisher: AnyPublisher<[SequenceStep], Never> {
        $capturedSteps.eraseToAnyPublisher()
    }

    private struct ActiveKey {
        let id: UUID
        let shortcut: KeyShortcut
        let startNanoseconds: UInt64
        let order: Int
    }

    private struct OrderedStep {
        let order: Int
        let step: SequenceStep
    }

    private let eventMonitor: EventMonitorProtocol
    private let clock: MonotonicClock
    private var recordingOriginNanoseconds: UInt64?
    private var activeKeys: [UInt16: ActiveKey] = [:]
    private var orderedSteps: [OrderedStep] = []
    private var nextOrder = 0
    private var singleCaptureCompletion: ((SequenceStep) -> Void)?

    init(
        eventMonitor: EventMonitorProtocol = SystemEventMonitor(mask: [.keyDown, .keyUp]),
        clock: MonotonicClock = SystemMonotonicClock()
    ) {
        self.eventMonitor = eventMonitor
        self.clock = clock
    }

    func startContinuousRecording() {
        begin(mode: .continuous, completion: nil)
    }

    func startSingleCapture(completion: @escaping (SequenceStep) -> Void) {
        begin(mode: .singleCapture, completion: completion)
    }

    @discardableResult
    func stopRecording() -> [SequenceStep] {
        guard mode != .idle else { return capturedSteps }

        finalizeActiveKeys(at: clock.now())
        eventMonitor.stop()
        singleCaptureCompletion = nil
        mode = .idle
        publishOrderedSteps()
        return capturedSteps
    }

    func cancelRecording() {
        eventMonitor.stop()
        singleCaptureCompletion = nil
        activeKeys.removeAll()
        orderedSteps.removeAll()
        capturedSteps = []
        recordingOriginNanoseconds = nil
        nextOrder = 0
        mode = .idle
    }

    private func begin(
        mode newMode: KeySequenceRecorderMode,
        completion: ((SequenceStep) -> Void)?
    ) {
        cancelRecording()
        mode = newMode
        singleCaptureCompletion = completion
        eventMonitor.start { [weak self] event in
            self?.process(event)
            return nil
        }
    }

    private func process(_ event: NSEvent) {
        guard mode != .idle else { return }

        switch event.type {
        case .keyDown:
            guard !event.isARepeat, activeKeys[event.keyCode] == nil else { return }
            let now = clock.now()
            if recordingOriginNanoseconds == nil {
                recordingOriginNanoseconds = now
            }
            let shortcut = KeyShortcut.from(event: event)
            activeKeys[event.keyCode] = ActiveKey(
                id: UUID(),
                shortcut: shortcut,
                startNanoseconds: now,
                order: nextOrder
            )
            nextOrder += 1

        case .keyUp:
            guard let activeKey = activeKeys.removeValue(forKey: event.keyCode) else { return }
            let step = makeStep(from: activeKey, endingAt: clock.now())

            if mode == .singleCapture {
                let completion = singleCaptureCompletion
                eventMonitor.stop()
                singleCaptureCompletion = nil
                mode = .idle
                capturedSteps = [step]
                completion?(step)
            } else {
                orderedSteps.append(OrderedStep(order: activeKey.order, step: step))
                publishOrderedSteps()
            }

        default:
            break
        }
    }

    private func finalizeActiveKeys(at endNanoseconds: UInt64) {
        for activeKey in activeKeys.values {
            orderedSteps.append(
                OrderedStep(
                    order: activeKey.order,
                    step: makeStep(from: activeKey, endingAt: endNanoseconds)
                )
            )
        }
        activeKeys.removeAll()
    }

    private func makeStep(from activeKey: ActiveKey, endingAt endNanoseconds: UInt64) -> SequenceStep {
        let origin = recordingOriginNanoseconds ?? activeKey.startNanoseconds
        let start = milliseconds(from: elapsed(from: origin, to: activeKey.startNanoseconds))
        let hold = max(1, milliseconds(from: elapsed(from: activeKey.startNanoseconds, to: endNanoseconds)))
        return SequenceStep(
            id: activeKey.id,
            startOffsetMilliseconds: start,
            holdDurationMilliseconds: hold,
            payload: .keyChord(activeKey.shortcut)
        )
    }

    private func publishOrderedSteps() {
        capturedSteps = orderedSteps
            .sorted { lhs, rhs in
                if lhs.step.startOffsetMilliseconds == rhs.step.startOffsetMilliseconds {
                    return lhs.order < rhs.order
                }
                return lhs.step.startOffsetMilliseconds < rhs.step.startOffsetMilliseconds
            }
            .map(\.step)
    }

    private func elapsed(from start: UInt64, to end: UInt64) -> UInt64 {
        end >= start ? end - start : 0
    }

    private func milliseconds(from nanoseconds: UInt64) -> Double {
        Double(nanoseconds) / 1_000_000
    }
}
