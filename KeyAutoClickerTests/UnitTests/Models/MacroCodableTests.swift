//
//  MacroCodableTests.swift
//  KeyAutoClickerTests
//
//  Created by Henry Abrahamsen on 5/2/26.
//

import XCTest
@testable import KeyAutoClicker

final class MacroCodableTests: XCTestCase {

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

    func testDecode_legacyMacroJSONWithoutEdgeLimits_usesDefault() throws {
        // Simulate a macro saved by a pre-edge-limits build by stripping the
        // edgeLimits key from the encoded JSON.
        let macro = Macro(name: "Legacy Macro", action: AnyMacroAction(MouseClickAction()))
        let legacyData = try encodingWithKeysRemoved(macro, removing: ["edgeLimits"])

        let decoded = try decode(legacyData)

        XCTAssertEqual(decoded.edgeLimits, .default)
        XCTAssertFalse(decoded.edgeLimits.isEnabled)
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
}
