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

        XCTAssertTrue(app.buttons["Create Auto Clicker"].waitForExistence(timeout: 20))
        XCTAssertTrue(app.staticTexts[traditional
            ? "歡迎使用 KeyAutoClicker" : "欢迎使用 KeyAutoClicker"].exists)
        capture(app, name: "\(language)-main")

        app.buttons["Create Auto Clicker"].click()
        let nameField = app.textFields["Macro Name Field"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 3))
        XCTAssertEqual(nameField.value as? String, traditional ? "自動點按" : "自动点击")
        XCTAssertTrue(app.staticTexts[traditional
            ? "新增動作：滑鼠點按" : "新建操作：鼠标点击"].exists)
        XCTAssertTrue(app.buttons["完成"].exists)
        capture(app, name: "\(language)-mouse-editor")
        app.buttons["取消"].click()

        let createSequence = app.buttons["Create Key Sequence"]
        XCTAssertTrue(createSequence.waitForExistence(timeout: 3))
        createSequence.click()
        let record = app.buttons["Record Sequence"]
        XCTAssertTrue(record.waitForExistence(timeout: 3))
        XCTAssertEqual(record.label, traditional ? "錄製" : "录制")
        XCTAssertEqual(app.buttons["Preview Sequence"].label, traditional ? "預覽一次" : "预览一次")
        XCTAssertEqual(app.buttons["Add Sequence Key"].label, traditional ? "加入按鍵" : "添加按键")
        capture(app, name: "\(language)-sequence-editor")
        app.buttons["取消"].click()

        app.typeKey(",", modifierFlags: .command)
        XCTAssertTrue(app.staticTexts[traditional
            ? "在選單列中顯示" : "在菜单栏中显示"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts[traditional ? "全域停止鍵" : "全局停止键"].exists)
        XCTAssertTrue(app.buttons["⎋"].exists)
        capture(app, name: "\(language)-settings")

        let support = app.buttons[traditional ? "支持開發者" : "支持开发者"]
        XCTAssertTrue(support.waitForExistence(timeout: 3))
        support.click()
        XCTAssertTrue(app.staticTexts[traditional
            ? "你將獲得" : "你将获得"].waitForExistence(timeout: 3))
        capture(app, name: "\(language)-support")
        app.buttons["完成"].click()

    }

    private func capture(_ app: XCUIApplication, name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
