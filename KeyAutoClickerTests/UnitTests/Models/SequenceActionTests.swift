//
//  SequenceActionTests.swift
//  KeyAutoClickerTests
//

import XCTest
@testable import KeyAutoClicker

final class SequenceActionTests: XCTestCase {
    private let a = KeyShortcut(key: "a", modifiers: [.command], keyCode: 0)
    private let d = KeyShortcut(key: "d", modifiers: [.shift], keyCode: 2)

    func testAnyMacroActionRoundTripPreservesTimelineAndModifiers() throws {
        let action = SequenceAction(
            steps: [
                step(key: a, start: 0, hold: 200),
                step(key: d, start: 50, hold: 75)
            ],
            repeatPauseMilliseconds: 325
        )

        let encoded = try JSONEncoder().encode(AnyMacroAction(action))
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        XCTAssertEqual(object["type"] as? String, "keySequence")

        let decoded = try JSONDecoder().decode(AnyMacroAction.self, from: encoded)
        XCTAssertEqual(decoded, AnyMacroAction(action))
        XCTAssertEqual((decoded.base as? SequenceAction)?.steps[0].shortcut?.modifiers, [.command])
    }

    func testDifferentKeysMayOverlapAndDurationUsesLatestKeyUp() {
        let action = SequenceAction(steps: [
            step(key: a, start: 0, hold: 200),
            step(key: d, start: 50, hold: 300)
        ])

        XCTAssertTrue(action.isValid)
        XCTAssertEqual(action.totalDurationMilliseconds, 350)
    }

    func testSamePhysicalKeyMayNotOverlapEvenWithDifferentModifiers() {
        let shiftedA = KeyShortcut(key: "a", modifiers: [.shift], keyCode: a.keyCode)
        let action = SequenceAction(steps: [
            step(key: a, start: 0, hold: 100),
            step(key: shiftedA, start: 99, hold: 50)
        ])

        XCTAssertFalse(action.isValid)
    }

    func testBackToBackSameKeyIsValid() {
        let action = SequenceAction(steps: [
            step(key: a, start: 0, hold: 100),
            step(key: a, start: 100, hold: 50)
        ])

        XCTAssertTrue(action.isValid)
    }

    func testValidationRejectsIncompleteAndInvalidTimings() {
        XCTAssertFalse(SequenceAction().isValid)
        XCTAssertFalse(SequenceAction(steps: [step(key: .never, start: 0, hold: 50)]).isValid)
        XCTAssertFalse(SequenceAction(steps: [step(key: KeyShortcut(), start: 0, hold: 50)]).isValid)
        XCTAssertFalse(SequenceAction(steps: [step(key: a, start: -1, hold: 50)]).isValid)
        XCTAssertFalse(SequenceAction(steps: [step(key: a, start: 0, hold: 0)]).isValid)
        XCTAssertFalse(SequenceAction(steps: [step(key: a, start: .infinity, hold: 50)]).isValid)
        XCTAssertFalse(SequenceAction(steps: [step(key: a, start: 0, hold: 50)], repeatPauseMilliseconds: -.leastNonzeroMagnitude).isValid)
    }

    func testChronologicalOrderingIsStableForEqualOffsets() {
        let later = step(key: d, start: 100, hold: 20)
        let firstTie = step(key: a, start: 0, hold: 20)
        let secondTie = step(key: d, start: 0, hold: 10)
        let action = SequenceAction(steps: [later, firstTie, secondTie])

        XCTAssertEqual(action.chronologicallyOrderedSteps.map(\.id), [firstTie.id, secondTie.id, later.id])
    }

    func testPartialDecodeUsesSafeDefaults() throws {
        let data = Data(#"{"steps":[]}"#.utf8)
        let decoded = try JSONDecoder().decode(SequenceAction.self, from: data)

        XCTAssertEqual(decoded.name, "Key Sequence")
        XCTAssertEqual(decoded.repeatPauseMilliseconds, SequenceAction.defaultRepeatPauseMilliseconds)
        XCTAssertFalse(decoded.isValid)
    }

    func testPartialStepDecodeUsesSafeDefaults() throws {
        let data = Data(#"{"startOffsetMilliseconds":25}"#.utf8)
        let decoded = try JSONDecoder().decode(SequenceStep.self, from: data)

        XCTAssertEqual(decoded.startOffsetMilliseconds, 25)
        XCTAssertEqual(decoded.holdDurationMilliseconds, SequenceAction.defaultHoldDurationMilliseconds)
        XCTAssertTrue(decoded.shortcut?.isNever == true)
    }

    func testDuplicatePreservesSequenceWhileGivingMacroANewIdentity() {
        let macro = Macro(
            name: "Sequence",
            action: AnyMacroAction(SequenceAction(steps: [step(key: a, start: 0, hold: 50)]))
        )

        let duplicate = macro.duplicate()

        XCTAssertNotEqual(duplicate.id, macro.id)
        XCTAssertEqual(duplicate.action, macro.action)
        XCTAssertEqual((duplicate.action.base as? SequenceAction)?.steps, (macro.action.base as? SequenceAction)?.steps)
    }

    func testMacroValidationUsesSequenceValidation() {
        var macro = Macro(name: "Sequence", action: AnyMacroAction(SequenceAction()))
        macro.repeatCount = 1
        XCTAssertFalse(macro.isValid)

        macro.action = AnyMacroAction(SequenceAction(steps: [step(key: a, start: 0, hold: 50)]))
        XCTAssertTrue(macro.isValid)
    }

    func testDescriptionSummarizesKeyCountAndDuration() {
        let action = SequenceAction(steps: [
            step(key: a, start: 0, hold: 50),
            step(key: d, start: 25, hold: 100)
        ])

        XCTAssertEqual(action.description, String(localized: "2 keys over 125 ms"))
    }

    private func step(key: KeyShortcut, start: Double, hold: Double) -> SequenceStep {
        SequenceStep(
            startOffsetMilliseconds: start,
            holdDurationMilliseconds: hold,
            payload: .keyChord(key)
        )
    }
}
