//
//  MacroCodableTests.swift
//  KeyAutoClickerTests
//
//  Created by Henry Abrahamsen on 5/2/26.
//

import XCTest
@testable import KeyAutoClicker

final class MacroCodableTests: XCTestCase {
    func testDecodeClampsEdgeLimitThresholdToSafetyBounds() throws {
        let tooSmall = Data(#"{"threshold":-25}"#.utf8)
        let tooLarge = Data(#"{"threshold":999}"#.utf8)

        XCTAssertEqual(
            try JSONDecoder().decode(EdgeLimits.self, from: tooSmall).threshold,
            EdgeLimitBounds.minThreshold
        )
        XCTAssertEqual(
            try JSONDecoder().decode(EdgeLimits.self, from: tooLarge).threshold,
            EdgeLimitBounds.maxThreshold
        )
    }


    private func encode(_ macro: Macro) throws -> Data {
        try JSONEncoder().encode(macro)
    }

    private func decode(_ data: Data) throws -> Macro {
        try JSONDecoder().decode(Macro.self, from: data)
    }

    // MARK: - Edge limits round-trip

    func testEncodeDecode_preservesEdgeLimits() throws {
        var macro = Macro(name: "Test", action: AnyMacroAction(MouseClickAction()))
        macro.edgeLimits = EdgeLimits(
            isEnabled: true,
            threshold: 12.5,
            topLeft: false,
            top: true,
            topRight: false,
            left: true,
            right: false,
            bottomLeft: true,
            bottom: false,
            bottomRight: true
        )

        let data = try encode(macro)
        let decoded = try decode(data)

        XCTAssertEqual(decoded.edgeLimits.isEnabled, true)
        XCTAssertEqual(decoded.edgeLimits.threshold, 12.5)
        XCTAssertEqual(decoded.edgeLimits.topLeft, false)
        XCTAssertEqual(decoded.edgeLimits.top, true)
        XCTAssertEqual(decoded.edgeLimits.topRight, false)
        XCTAssertEqual(decoded.edgeLimits.left, true)
        XCTAssertEqual(decoded.edgeLimits.right, false)
        XCTAssertEqual(decoded.edgeLimits.bottomLeft, true)
        XCTAssertEqual(decoded.edgeLimits.bottom, false)
        XCTAssertEqual(decoded.edgeLimits.bottomRight, true)
    }

    func testEncodeDecode_defaultEdgeLimits_roundTrips() throws {
        let macro = Macro(name: "Test", action: AnyMacroAction(MouseClickAction()))
        let data = try encode(macro)
        let decoded = try decode(data)
        XCTAssertEqual(decoded.edgeLimits, .default)
    }

    // MARK: - Backward compatibility

    /// Encodes a macro, removes the named keys at the top level, then
    /// re-encodes — used to simulate JSON saved before a key existed.
    private func encodingWithKeysRemoved(_ macro: Macro, removing keys: [String]) throws -> Data {
        let data = try encode(macro)
        guard var dict = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            XCTFail("Could not parse encoded macro as dictionary")
            return data
        }
        for key in keys { dict.removeValue(forKey: key) }
        return try JSONSerialization.data(withJSONObject: dict)
    }

    /// Mutates the named subfield of an object key in encoded JSON.
    private func encodingWithSubfield(_ macro: Macro, replacing key: String, with value: Any) throws -> Data {
        let data = try encode(macro)
        guard var dict = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            XCTFail("Could not parse encoded macro as dictionary")
            return data
        }
        dict[key] = value
        return try JSONSerialization.data(withJSONObject: dict)
    }

    private func encodingWithActionData(_ macro: Macro, data actionData: [String: Any]) throws -> Data {
        let data = try encode(macro)
        guard var dict = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              var action = dict["action"] as? [String: Any] else {
            XCTFail("Could not parse encoded macro action as dictionary")
            return data
        }
        action["data"] = actionData
        dict["action"] = action
        return try JSONSerialization.data(withJSONObject: dict)
    }

    private func encodingWithTopLevelFields(_ macro: Macro, fields: [String: Any]) throws -> Data {
        let data = try encode(macro)
        guard var dict = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            XCTFail("Could not parse encoded macro as dictionary")
            return data
        }
        fields.forEach { dict[$0.key] = $0.value }
        return try JSONSerialization.data(withJSONObject: dict)
    }

    func testDecode_legacyMacroJSONWithoutEdgeLimits_usesDefault() throws {
        // Simulate a macro saved by a pre-edge-limits build by stripping the
        // edgeLimits key from the encoded JSON.
        let macro = Macro(name: "Legacy Macro", action: AnyMacroAction(MouseClickAction()))
        let legacyData = try encodingWithKeysRemoved(macro, removing: ["edgeLimits"])

        let decoded = try decode(legacyData)

        XCTAssertEqual(decoded.edgeLimits, .default)
        XCTAssertFalse(decoded.edgeLimits.isEnabled)
    }

    // MARK: - Emoji

    func testEncodeDecode_preservesEmoji() throws {
        var macro = Macro(name: "Pizza Macro", action: AnyMacroAction(MouseClickAction()))
        macro.emoji = "🍕"

        let data = try encode(macro)
        let decoded = try decode(data)

        XCTAssertEqual(decoded.emoji, "🍕")
    }

    func testEncodeDecode_preservesMultiCodepointEmoji() throws {
        // Family / ZWJ emoji are multiple Unicode scalars but a single grapheme.
        var macro = Macro(name: "Family", action: AnyMacroAction(MouseClickAction()))
        macro.emoji = "👨‍👩‍👧"

        let data = try encode(macro)
        let decoded = try decode(data)

        XCTAssertEqual(decoded.emoji, "👨‍👩‍👧")
    }

    func testDecode_legacyMacroJSONWithoutEmoji_defaultsToEmpty() throws {
        // Simulate a macro saved before the emoji field existed.
        var macro = Macro(name: "Legacy", action: AnyMacroAction(MouseClickAction()))
        macro.emoji = "🚀"
        let legacyData = try encodingWithKeysRemoved(macro, removing: ["emoji"])

        let decoded = try decode(legacyData)

        XCTAssertEqual(decoded.emoji, "")
    }

    func testDecode_legacyNoSoundValues_normalizesToStableSoundID() throws {
        let macro = Macro(name: "Legacy Sound", action: AnyMacroAction(MouseClickAction()))
        let legacyData = try encodingWithTopLevelFields(
            macro,
            fields: [
                "soundOnClick": SoundCatalog.legacyNoSoundName,
                "soundOnStart": SoundCatalog.legacyNoSoundName
            ]
        )

        let decoded = try decode(legacyData)

        XCTAssertEqual(decoded.soundOnClick, SoundCatalog.noSoundID)
        XCTAssertEqual(decoded.soundOnStart, SoundCatalog.noSoundID)
    }

    func testEncode_newNoSoundValues_usesStableSoundID() throws {
        let macro = Macro(name: "Stable Sound", action: AnyMacroAction(MouseClickAction()))
        let data = try encode(macro)
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])

        XCTAssertEqual(object["soundOnClick"] as? String, SoundCatalog.noSoundID)
        XCTAssertEqual(object["soundOnStart"] as? String, SoundCatalog.noSoundID)
    }

    func testDisplayName_includesEmojiPrefix_whenSet() {
        var macro = Macro(name: "Click", action: AnyMacroAction(MouseClickAction()))
        XCTAssertEqual(macro.displayName, "Click")

        macro.emoji = "⚡️"
        XCTAssertEqual(macro.displayName, "⚡️ Click")
    }

    func testDecode_partialEdgeLimitsJSON_fillsMissingFieldsWithDefaults() throws {
        // edgeLimits payload contains only `isEnabled`. All 8 zone toggles and
        // threshold should fall back to defaults via decodeIfPresent.
        let macro = Macro(name: "Partial", action: AnyMacroAction(MouseClickAction()))
        let partialData = try encodingWithSubfield(
            macro,
            replacing: "edgeLimits",
            with: ["isEnabled": true]
        )

        let decoded = try decode(partialData)

        XCTAssertTrue(decoded.edgeLimits.isEnabled)
        XCTAssertEqual(decoded.edgeLimits.threshold, 5.0)
        XCTAssertTrue(decoded.edgeLimits.topLeft)
        XCTAssertTrue(decoded.edgeLimits.top)
        XCTAssertTrue(decoded.edgeLimits.topRight)
        XCTAssertTrue(decoded.edgeLimits.left)
        XCTAssertTrue(decoded.edgeLimits.right)
        XCTAssertTrue(decoded.edgeLimits.bottomLeft)
        XCTAssertTrue(decoded.edgeLimits.bottom)
        XCTAssertTrue(decoded.edgeLimits.bottomRight)
    }

    func testDecode_invalidRandomDelayRange_fallsBackToDefaultRange() throws {
        var macro = Macro(name: "Bad Range", action: AnyMacroAction(MouseClickAction()))
        macro.randomDelay = true
        macro.randomDelayRange = 0.5...1.5
        let data = try encodingWithTopLevelFields(
            macro,
            fields: [
                "randomDelayRangeLowerBound": 2.0,
                "randomDelayRangeUpperBound": 1.0
            ]
        )

        let decoded = try decode(data)

        XCTAssertEqual(decoded.randomDelayRange, 0.9...1.1)
        XCTAssertTrue(decoded.isValid)
    }

    func testDecode_partialMouseClickActionJSON_fillsMissingFieldsWithDefaults() throws {
        let macro = Macro(name: "Partial Click", action: AnyMacroAction(MouseClickAction()))
        let partialData = try encodingWithActionData(macro, data: ["clickCount": 2])

        let decoded = try decode(partialData)

        let action = try XCTUnwrap(decoded.action.base as? MouseClickAction)
        XCTAssertEqual(action.clickCount, 2)
        XCTAssertEqual(action.clickType, .left)
        XCTAssertFalse(action.moveMouse)
        XCTAssertEqual(action.moveRange, -5...5)
        XCTAssertFalse(action.flipY)
    }

    func testDecode_partialKeyPressActionJSON_fillsMissingFieldsWithDefaults() throws {
        let macro = Macro(name: "Partial Key", action: AnyMacroAction(KeyPressAction()))
        let partialData = try encodingWithActionData(macro, data: [:])

        let decoded = try decode(partialData)

        let action = try XCTUnwrap(decoded.action.base as? KeyPressAction)
        XCTAssertTrue(action.keyShortcut.isNever)
        XCTAssertTrue(action.simulatedKey.isNever)
        XCTAssertEqual(action.name, "Key Press")
    }
}
