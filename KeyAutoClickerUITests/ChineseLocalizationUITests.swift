import XCTest

final class ChineseLocalizationUITests: XCTestCase {
    func testSimplifiedChineseScreens() {
        verifyScreens(language: "zh-Hans", locale: "zh_CN", traditional: false)
    }

    func testTraditionalChineseScreens() {
        verifyScreens(language: "zh-Hant", locale: "zh_TW", traditional: true)
    }

    private func verifyScreens(language: String, locale: String, traditional: Bool) {
        continueAfterFailure = false
        let app = XCUIApplication()
        // AppKit otherwise treats locale argument values as files to open and
        // suppresses the app's initial window during these localized launches.
        app.launchArguments = [
            "--uitesting", "--reset-state", "--uitesting-show-main-window",
            "-AppleLanguages", "(\(language))", "-AppleLocale", locale,
            "-ApplePersistenceIgnoreState", "YES",
            "-NSTreatUnknownArgumentsAsOpen", "NO"
        ]
        addTeardownBlock { app.terminate() }
        app.launch()
        app.activate()

        let createClicker = app.buttons["Create Auto Clicker"]
        XCTAssertTrue(createClicker.waitForExistence(timeout: UITiming.launch))
        XCTAssertTrue(app.staticTexts[traditional
            ? "歡迎使用 KeyAutoClicker" : "欢迎使用 KeyAutoClicker"].exists)
        capture(app, name: "\(language)-main")

        clickWhenReady(createClicker)
        let nameField = app.textFields["Macro Name Field"]
        XCTAssertTrue(nameField.waitForExistence(timeout: UITiming.element))
        XCTAssertEqual(nameField.value as? String, traditional ? "自動點按" : "自动点击")
        XCTAssertTrue(app.staticTexts[traditional
            ? "新增動作：滑鼠點按" : "新建操作：鼠标点击"].exists)
        XCTAssertTrue(app.buttons["完成"].exists)
        capture(app, name: "\(language)-mouse-editor")
        clickWhenReady(app.buttons["取消"])

        let createSequence = app.buttons["Create Key Sequence"]
        XCTAssertTrue(createSequence.waitForExistence(timeout: UITiming.element))
        clickWhenReady(createSequence)
        let record = app.buttons["Record Sequence"]
        XCTAssertTrue(record.waitForExistence(timeout: UITiming.element))
        XCTAssertEqual(record.label, traditional ? "錄製" : "录制")
        XCTAssertEqual(app.buttons["Preview Sequence"].label, traditional ? "預覽一次" : "预览一次")
        XCTAssertEqual(app.buttons["Add Sequence Key"].label, traditional ? "加入按鍵" : "添加按键")
        capture(app, name: "\(language)-sequence-editor")
        clickWhenReady(app.buttons["取消"])

        app.typeKey(",", modifierFlags: .command)
        XCTAssertTrue(app.staticTexts[traditional
            ? "在選單列中顯示" : "在菜单栏中显示"].waitForExistence(timeout: UITiming.element))
        XCTAssertTrue(app.staticTexts[traditional ? "全域停止鍵" : "全局停止键"].exists)
        // Matched by identifier, not by the glyph: the main window stays open
        // behind Settings and its bottom bar shows the same shortcut.
        let stopShortcut = app.buttons["Global Stop Shortcut"]
        XCTAssertTrue(stopShortcut.waitForExistence(timeout: UITiming.element))
        XCTAssertEqual(stopShortcut.label, "⎋")
        capture(app, name: "\(language)-settings")

        let support = app.buttons[traditional ? "支持開發者" : "支持开发者"]
        XCTAssertTrue(support.waitForExistence(timeout: UITiming.element))
        clickWhenReady(support)
        XCTAssertTrue(app.staticTexts[traditional
            ? "你將獲得" : "你将获得"].waitForExistence(timeout: UITiming.element))
        capture(app, name: "\(language)-support")
        clickWhenReady(app.buttons["完成"])
    }

    private func capture(_ app: XCUIApplication, name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
