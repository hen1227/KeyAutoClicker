//
//  LocalizationTests.swift
//  KeyAutoClickerTests
//

import Foundation
import XCTest

final class LocalizationTests: XCTestCase {
    private let supportedLanguages = ["es", "fr", "ja", "zh-Hans", "zh-Hant"]

    /// Keys Xcode extracts from `TextField("", …)` placeholders and bare
    /// interpolations. They carry no prose, are marked "Don't Translate" in the
    /// catalog, and correctly fall back to the source value at runtime.
    private let untranslatedKeys: Set<String> = ["", "%@", "%lld", "%@\u{00D7}"]

    private func isMarkedDoNotTranslate(_ entry: [String: Any]) -> Bool {
        (entry["shouldTranslate"] as? Bool) == false
    }

    private var catalogURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("KeyAutoClicker/Localizable.xcstrings")
    }

    private func catalogStrings() throws -> [String: [String: Any]] {
        let data = try Data(contentsOf: catalogURL)
        let root = try XCTUnwrap(
            JSONSerialization.jsonObject(with: data) as? [String: Any]
        )
        return try XCTUnwrap(root["strings"] as? [String: [String: Any]])
    }

    private func localizedBundle(for language: String) throws -> Bundle {
        let bundleURL = try XCTUnwrap(
            Bundle.main.url(forResource: language, withExtension: "lproj"),
            "Missing compiled \(language) localization"
        )
        return try XCTUnwrap(Bundle(url: bundleURL))
    }

    private func localized(_ key: String, language: String) throws -> String {
        try localizedBundle(for: language)
            .localizedString(forKey: key, value: nil, table: nil)
    }

    private func localizedFormat(
        _ key: String,
        language: String,
        arguments: CVarArg...
    ) throws -> String {
        let format = try localized(key, language: language)
        return String(
            format: format,
            locale: Locale(identifier: language),
            arguments: arguments
        )
    }

    private func formatSpecifiers(in value: String) throws -> [String] {
        let expression = try NSRegularExpression(
            pattern: #"%(\d+\$)?(ll)?[@dDuUxXoOfFeEgGcCsSpaAi]"#
        )
        let range = NSRange(value.startIndex..., in: value)
        return expression.matches(in: value, range: range)
            .compactMap { Range($0.range, in: value) }
            .map { String(value[$0]) }
            .map {
                $0.replacingOccurrences(
                    of: #"^%\d+\$"#,
                    with: "%",
                    options: .regularExpression
                )
            }
            .sorted()
    }

    func testCatalogHasCompleteTranslationsAndNoStaleEntries() throws {
        var skipped: Set<String> = []

        for (key, entry) in try catalogStrings() {
            if isMarkedDoNotTranslate(entry) {
                skipped.insert(key)
                continue
            }

            XCTAssertNotEqual(
                entry["extractionState"] as? String,
                "stale",
                "Stale catalog entry: \(key)"
            )

            let localizations = try XCTUnwrap(
                entry["localizations"] as? [String: Any],
                "Missing localizations for \(key)"
            )

            for language in supportedLanguages {
                let localization = try XCTUnwrap(
                    localizations[language] as? [String: Any],
                    "Missing \(language) localization for \(key)"
                )
                let stringUnit = try XCTUnwrap(
                    localization["stringUnit"] as? [String: Any],
                    "Missing \(language) string unit for \(key)"
                )
                XCTAssertEqual(
                    stringUnit["state"] as? String,
                    "translated",
                    "Untranslated \(language) value for \(key)"
                )
                let value = try XCTUnwrap(
                    stringUnit["value"] as? String,
                    "Missing \(language) value for \(key)"
                )
                XCTAssertFalse(value.isEmpty, "Empty \(language) translation for \(key)")
            }
        }

        XCTAssertEqual(
            skipped,
            untranslatedKeys,
            "Unexpected set of \"Don\u{2019}t Translate\" keys"
        )
    }

    func testGrammarSensitiveCompositionsInEveryLanguage() throws {
        let expectedTitles = [
            "es": "Nueva acción: Clic del ratón",
            "fr": "Nouvelle action\u{00A0}: Clic souris",
            "ja": "新規アクション：マウスクリック",
            "zh-Hans": "新建操作：鼠标点击",
            "zh-Hant": "新增動作：滑鼠點按"
        ]
        let expectedEdgeMessages = [
            "es": "El cursor alcanzó la zona: esquina superior izquierda",
            "fr": "Le curseur a atteint la zone\u{00A0}: coin supérieur gauche",
            "ja": "カーソルが左上隅に到達しました",
            "zh-Hans": "指针已进入区域：左上角",
            "zh-Hant": "游標已進入區域：左上角"
        ]
        let expectedFallbackTitles = [
            "es": "No se puede ejecutar esta macro",
            "fr": "Impossible d’exécuter cette macro",
            "ja": "このマクロを実行できません",
            "zh-Hans": "无法运行此宏",
            "zh-Hant": "無法執行此巨集"
        ]

        for language in supportedLanguages {
            let actionName = try localized("Mouse Click", language: language)
            XCTAssertEqual(
                try localizedFormat(
                    "New action: %@",
                    language: language,
                    arguments: actionName
                ),
                expectedTitles[language]
            )

            let zoneName = try localized("top-left corner", language: language)
            XCTAssertEqual(
                try localizedFormat(
                    "Cursor reached zone: %@",
                    language: language,
                    arguments: zoneName
                ),
                expectedEdgeMessages[language]
            )

            let fallbackName = try localized("this macro", language: language)
            XCTAssertEqual(
                try localizedFormat(
                    "Can't Run %@",
                    language: language,
                    arguments: fallbackName
                ),
                expectedFallbackTitles[language]
            )
        }
    }

    func testFormatSpecifiersMatchTheSourceLanguage() throws {
        for (key, entry) in try catalogStrings() where !isMarkedDoNotTranslate(entry) {
            let sourceSpecifiers = try formatSpecifiers(in: key)
            let localizations = try XCTUnwrap(
                entry["localizations"] as? [String: Any]
            )

            for language in supportedLanguages {
                let localization = try XCTUnwrap(
                    localizations[language] as? [String: Any]
                )
                let stringUnit = try XCTUnwrap(
                    localization["stringUnit"] as? [String: Any]
                )
                let value = try XCTUnwrap(stringUnit["value"] as? String)
                XCTAssertEqual(
                    try formatSpecifiers(in: value),
                    sourceSpecifiers,
                    "Format specifier mismatch in \(language) value for \(key)"
                )
            }
        }
    }

    func testChineseCoordinateDescriptionsPreserveArgumentOrder() throws {
        // The mouse-button name is a noun phrase ("鼠标左键"), so each description
        // template supplies its own verb. That keeps "mouse down"/"mouse up" from
        // contradicting a button name that used to read "点击左键".
        let verbs = [
            "zh-Hans": (click: "点击", down: "按下", up: "松开"),
            "zh-Hant": (click: "點按", down: "按下", up: "放開")
        ]

        for (language, verb) in verbs {
            let click = try localized("Left Click", language: language)

            XCTAssertEqual(
                try localizedFormat(
                    "%@ at (%lld, %lld)",
                    language: language,
                    arguments: click, Int64(120), Int64(340)
                ),
                "在 (120, 340) \(verb.click)\(click)"
            )
            XCTAssertEqual(
                try localizedFormat(
                    "%@ %lldx at (%lld, %lld)",
                    language: language,
                    arguments: click, Int64(2), Int64(120), Int64(340)
                ),
                "在 (120, 340) \(verb.click)\(click) 2 次"
            )
            XCTAssertEqual(
                try localizedFormat(
                    "%@ mouse down at (%lld, %lld)",
                    language: language,
                    arguments: click, Int64(120), Int64(340)
                ),
                "在 (120, 340) \(verb.down)\(click)"
            )
            XCTAssertEqual(
                try localizedFormat(
                    "%@ mouse up at (%lld, %lld)",
                    language: language,
                    arguments: click, Int64(120), Int64(340)
                ),
                "在 (120, 340) \(verb.up)\(click)"
            )
        }
    }

    /// French puts a space before `: ; ! ?` and inside `« »`. A plain space lets the
    /// punctuation wrap onto the next line, so the catalog uses U+00A0 throughout.
    func testFrenchUsesNonBreakingSpaceBeforeDoublePunctuation() throws {
        // A plain U+0020 or narrow U+202F before `: ; ! ? »`, or after `«`.
        let offenders = try NSRegularExpression(
            pattern: #"\S[ \u202F][:;!?\u00BB]|\u00AB[ \u202F]"#
        )

        for (key, entry) in try catalogStrings() where !isMarkedDoNotTranslate(entry) {
            let localizations = try XCTUnwrap(entry["localizations"] as? [String: Any])
            let localization = try XCTUnwrap(localizations["fr"] as? [String: Any])
            let stringUnit = try XCTUnwrap(localization["stringUnit"] as? [String: Any])
            let value = try XCTUnwrap(stringUnit["value"] as? String)

            XCTAssertEqual(
                offenders.numberOfMatches(in: value, range: NSRange(value.startIndex..., in: value)),
                0,
                "French value for \(key) needs U+00A0 before double punctuation: \(value)"
            )
        }
    }

    func testChineseRegionalPreferencesSelectTheCorrectScript() {
        let localizations = Bundle.main.localizations
        for (preference, expected) in [
            ("zh-CN", "zh-Hans"),
            ("zh-SG", "zh-Hans"),
            ("zh-TW", "zh-Hant"),
            ("zh-HK", "zh-Hant")
        ] {
            XCTAssertEqual(
                Bundle.preferredLocalizations(from: localizations, forPreferences: [preference]).first,
                expected,
                "Incorrect localization for \(preference)"
            )
        }
    }

    func testSingularAndPluralCountCopyInEveryLanguage() throws {
        let expectedSingular = [
            "es": "1 macro activa",
            "fr": "1 macro active",
            "ja": "1件実行中",
            "zh-Hans": "1 个宏正在运行",
            "zh-Hant": "1 個巨集執行中"
        ]
        let expectedPlural = [
            "es": "2 macros activas",
            "fr": "2 macros actives",
            "ja": "2件実行中",
            "zh-Hans": "2 个宏正在运行",
            "zh-Hant": "2 個巨集執行中"
        ]

        let expectedZero = [
            "es": "Sin macros activas",
            "fr": "Aucune macro active",
            "ja": "実行中のマクロなし",
            "zh-Hans": "没有正在运行的宏",
            "zh-Hant": "沒有執行中的巨集"
        ]

        for language in supportedLanguages {
            XCTAssertEqual(
                try localized("No active macros", language: language),
                expectedZero[language]
            )
            XCTAssertEqual(
                try localized("1 active macro", language: language),
                expectedSingular[language]
            )
            XCTAssertEqual(
                try localizedFormat(
                    "%lld active macros",
                    language: language,
                    arguments: Int64(2)
                ),
                expectedPlural[language]
            )
        }
    }
}
