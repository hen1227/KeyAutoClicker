//
//  KeySequenceRecorderServiceTests.swift
//  KeyAutoClickerTests
//

import AppKit
import XCTest
@testable import KeyAutoClicker

final class KeySequenceRecorderServiceTests: XCTestCase {
    private var monitor: MockEventMonitor!
    private var clock: MockMonotonicClock!
    private var sut: KeySequenceRecorderService!

    override func setUp() {
        super.setUp()
        monitor = MockEventMonitor()
        clock = MockMonotonicClock(startNanos: 1_000_000_000)
        sut = KeySequenceRecorderService(eventMonitor: monitor, clock: clock)
    }

    override func tearDown() {
        sut.cancelRecording()
        sut = nil
        clock = nil
        monitor = nil
        super.tearDown()
    }

    func testContinuousRecordingCapturesOverlappingKeysAndNormalizesFirstDown() {
        sut.startContinuousRecording()
        monitor.simulateEvent(event(.keyDown, key: "w", code: 13, modifiers: []))
        clock.advance(byMilliseconds: 25)
        monitor.simulateEvent(event(.keyDown, key: "d", code: 2, modifiers: [.shift]))
        clock.advance(byMilliseconds: 50)
        monitor.simulateEvent(event(.keyUp, key: "d", code: 2, modifiers: [.shift]))
        clock.advance(byMilliseconds: 25)
        monitor.simulateEvent(event(.keyUp, key: "w", code: 13, modifiers: []))

        let steps = sut.stopRecording()
        XCTAssertEqual(steps.count, 2)
        XCTAssertEqual(steps[0].startOffsetMilliseconds, 0)
        XCTAssertEqual(steps[0].holdDurationMilliseconds, 100)
        XCTAssertEqual(steps[1].startOffsetMilliseconds, 25)
        XCTAssertEqual(steps[1].holdDurationMilliseconds, 50)
        XCTAssertEqual(steps[1].shortcut?.modifiers, [.shift])
    }

    func testAutoRepeatAndDuplicateDownAreIgnored() {
        sut.startContinuousRecording()
        monitor.simulateEvent(event(.keyDown, key: "a", code: 0, modifiers: []))
        clock.advance(byMilliseconds: 10)
        monitor.simulateEvent(event(.keyDown, key: "a", code: 0, modifiers: [], isRepeat: true))
        monitor.simulateEvent(event(.keyDown, key: "a", code: 0, modifiers: []))
        clock.advance(byMilliseconds: 20)
        monitor.simulateEvent(event(.keyUp, key: "a", code: 0, modifiers: []))

        let steps = sut.stopRecording()
        XCTAssertEqual(steps.count, 1)
        XCTAssertEqual(steps[0].holdDurationMilliseconds, 30)
    }

    func testStopFinalizesKeysThatAreStillHeld() {
        sut.startContinuousRecording()
        monitor.simulateEvent(event(.keyDown, key: "a", code: 0, modifiers: [.command]))
        clock.advance(byMilliseconds: 80)

        let steps = sut.stopRecording()
        XCTAssertEqual(steps.count, 1)
        XCTAssertEqual(steps[0].holdDurationMilliseconds, 80)
        XCTAssertEqual(steps[0].shortcut?.modifiers, [.command])
        XCTAssertFalse(monitor.isMonitoring)
    }

    func testSingleCaptureCompletesAfterKeyUp() {
        var result: SequenceStep?
        sut.startSingleCapture { result = $0 }
        monitor.simulateEvent(event(.keyDown, key: "k", code: 40, modifiers: [.command, .option]))
        clock.advance(byMilliseconds: 42)
        XCTAssertNil(result)

        monitor.simulateEvent(event(.keyUp, key: "k", code: 40, modifiers: [.command, .option]))
        XCTAssertEqual(result?.holdDurationMilliseconds, 42)
        XCTAssertEqual(result?.shortcut?.modifiers, [.command, .option])
        XCTAssertEqual(sut.mode, .idle)
        XCTAssertFalse(monitor.isMonitoring)
    }

    func testCancelDiscardsCapturedKeys() {
        sut.startContinuousRecording()
        monitor.simulateEvent(event(.keyDown, key: "a", code: 0, modifiers: []))
        sut.cancelRecording()

        XCTAssertEqual(sut.mode, .idle)
        XCTAssertTrue(sut.stopRecording().isEmpty)
    }

    private func event(
        _ type: NSEvent.EventType,
        key: String,
        code: UInt16,
        modifiers: NSEvent.ModifierFlags,
        isRepeat: Bool = false
    ) -> NSEvent {
        MockNSEvent(
            type: type,
            keyCode: code,
            charactersIgnoringModifiers: key,
            modifierFlags: modifiers,
            isARepeat: isRepeat
        )
    }
}
