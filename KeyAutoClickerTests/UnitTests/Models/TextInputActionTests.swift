//
//  TextInputActionTests.swift
//  KeyAutoClickerTests
//

import XCTest
@testable import KeyAutoClicker

final class TextInputActionTests: XCTestCase {

    private func encode(_ action: TextInputAction) throws -> Data {
        try JSONEncoder().encode(action)
    }

    private func decode(_ data: Data) throws -> TextInputAction {
        try JSONDecoder().decode(TextInputAction.self, from: data)
    }

    func testDefaultInit_hasExpectedDefaults() {
        let action = TextInputAction()
        XCTAssertEqual(action.name, "Type Text")
        XCTAssertEqual(action.text, "")
        XCTAssertEqual(action.perCharacterDelay, 0.005, accuracy: 1e-9)
        XCTAssertEqual(action.type, .textInput)
    }

    func testDescription_emptyText() {
        let action = TextInputAction()
        XCTAssertEqual(action.description, String(localized: "Type (empty)"))
    }

    func testDescription_shortText() {
        let action = TextInputAction(text: "hello")
        let preview = action.text
        let suffix = ""
        XCTAssertEqual(action.description, String(localized: "Type \"\(preview)\(suffix)\""))
    }

    func testDescription_longTextIsTruncated() {
        let action = TextInputAction(text: String(repeating: "a", count: 40))
        let preview = action.text.prefix(30)
        let suffix = "…"
        XCTAssertEqual(action.description, String(localized: "Type \"\(preview)\(suffix)\""))
    }

    func testEncodeDecode_preservesAllFields() throws {
        let original = TextInputAction(
            text: "Hello, world! — café 🍕\nNew line",
            perCharacterDelay: 0.025
        )

        let decoded = try decode(try encode(original))

        XCTAssertEqual(decoded.id, original.id)
        XCTAssertEqual(decoded.name, original.name)
        XCTAssertEqual(decoded.text, original.text)
        XCTAssertEqual(decoded.perCharacterDelay, original.perCharacterDelay)
    }

    func testDecode_missingFields_usesDefaults() throws {
        let json = "{}".data(using: .utf8)!
        let decoded = try decode(json)

        XCTAssertEqual(decoded.name, "Type Text")
        XCTAssertEqual(decoded.text, "")
        XCTAssertEqual(decoded.perCharacterDelay, 0.005, accuracy: 1e-9)
    }

    func testAnyMacroAction_roundTripsTextInput() throws {
        let original = TextInputAction(text: "abc", perCharacterDelay: 0.01)
        let wrapped = AnyMacroAction(original)

        let data = try JSONEncoder().encode(wrapped)
        let decoded = try JSONDecoder().decode(AnyMacroAction.self, from: data)

        guard let unwrapped = decoded.base as? TextInputAction else {
            XCTFail("Decoded action is not a TextInputAction")
            return
        }
        XCTAssertEqual(unwrapped.text, "abc")
        XCTAssertEqual(unwrapped.perCharacterDelay, 0.01)
    }

    func testMacroIsValid_textInputWithEmptyText_isInvalid() {
        let macro = Macro(name: "Test", action: AnyMacroAction(TextInputAction()))
        XCTAssertFalse(macro.isValid)
    }

    func testMacroIsValid_textInputWithText_isValid() {
        let macro = Macro(name: "Test", action: AnyMacroAction(TextInputAction(text: "hi")))
        XCTAssertTrue(macro.isValid)
    }
}
