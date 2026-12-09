//
//  LocalizationTests.swift
//  KeyAutoClickerTests
//

import Foundation
import XCTest

final class LocalizationTests: XCTestCase {
    private let supportedLanguages = ["es", "fr", "ja", "zh-Hans", "zh-Hant"]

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
        for (key, entry) in try catalogStrings() {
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
                if !key.isEmpty {
                    XCTAssertFalse(value.isEmpty, "Empty \(language) translation for \(key)")
                }
            }
        }
    }

    func testGrammarSensitiveCompositionsInEveryLanguage() throws {
        let expectedTitles = [
            "es": "Nueva acción: Clic del ratón",
            "fr": "Nouvelle action : Clic souris",
            "ja": "新規アクション：マウスクリック",
            "zh-Hans": "新建操作：鼠标点击",
            "zh-Hant": "新增動作：滑鼠點按"
        ]
        let expectedEdgeMessages = [
            "es": "El cursor alcanzó la zona: esquina superior izquierda",
            "fr": "Le curseur a atteint la zone : coin supérieur gauche",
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
        for (key, entry) in try catalogStrings() {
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
        for language in ["zh-Hans", "zh-Hant"] {
            let click = try localized("Left Click", language: language)
            XCTAssertEqual(
                try localizedFormat(
                    "%@ at (%lld, %lld)",
                    language: language,
                    arguments: click, Int64(120), Int64(340)
                ),
                "在 (120, 340) \(click)"
            )
            XCTAssertEqual(
                try localizedFormat(
                    "%@ %lldx at (%lld, %lld)",
                    language: language,
                    arguments: click, Int64(2), Int64(120), Int64(340)
                ),
                "在 (120, 340) \(click) 2 次"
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

        for language in supportedLanguages {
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
