//
//  MacroEditorUITests.swift
//  KeyAutoClickerUITests
//
//  Created by Henry Abrahamsen on 10/29/25
//

import XCTest

final class MacroEditorUITests: XCTestCase {

    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["--uitesting", "--reset-state", "--uitesting-show-main-window"]
        app.launch()
    }

    func testEditor_ElementsExist() {
        // 1. Navigate to Editor
        XCTAssertTrue(openNewMacroEditor())
        
        // 2. Verify all major inputs are visible
        XCTAssertTrue(app.textFields["Macro Name Field"].exists)
        XCTAssertTrue(app.textFields["Delay Field"].exists)
        XCTAssertTrue(app.buttons["Done"].exists)
        XCTAssertTrue(app.buttons["Cancel"].exists)
    }

    func testEditor_TimingSynchronization_UI() {
        // 1. Navigate to Editor
        XCTAssertTrue(openNewMacroEditor())
        
        // 2. Find Delay field
        let delayField = app.textFields["Delay Field"]
        XCTAssertTrue(delayField.waitForExistence(timeout: UITiming.element))
        
        // 3. Type "500"
        clickWhenReady(delayField)
        delayField.doubleClick()
        delayField.typeKey("a", modifierFlags: .command) // Select All
        delayField.typeText("500")
        
        // 4. Hit Enter to confirm (trigger onSubmit)
        delayField.typeKey(.return, modifierFlags: [])
        
        // 5. VISUAL CHECK: Does the CPS field now say "2.00"?
        // We find the text field that contains the value "2.00"
        let cpsField = app.textFields.containing(NSPredicate(format: "value == '2.00'")).firstMatch
        
        XCTAssertTrue(
            cpsField.waitForExistence(timeout: UITiming.element),
            "Entering 500ms delay should visually update CPS field to 2.00"
        )
    }

    func testEditor_CancelButton_DismissesSheet() {
        // 1. Navigate to Editor
        XCTAssertTrue(openNewMacroEditor())
        
        // 2. Click Cancel
        clickWhenReady(app.buttons["Cancel"])
        
        // 3. Verify Sheet is gone
        let doneButton = app.buttons["Done"]
        let doesNotExist = NSPredicate(format: "exists == false")
        
        expectation(for: doesNotExist, evaluatedWith: doneButton, handler: nil)
        waitForExpectations(timeout: UITiming.element, handler: nil)
    }

    func testKeySequenceEditor_IntegratedControlsExist() {
        XCTAssertTrue(openNewKeySequenceEditor())

        XCTAssertTrue(app.buttons["Record Sequence"].waitForExistence(timeout: UITiming.element))
        XCTAssertTrue(app.otherElements["Sequence Timeline"].exists == false)
        XCTAssertTrue(app.buttons["Add Sequence Key"].exists)
        XCTAssertTrue(app.buttons["Preview Sequence"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["Sequence Timing Section"].exists)
        XCTAssertTrue(app.buttons["Done"].exists)
    }

    // MARK: - Helper
    
    @discardableResult
    func openNewMacroEditor() -> Bool {
        openEditor(named: "Create Auto Clicker")
    }

    @discardableResult
    func openNewKeySequenceEditor() -> Bool {
        openEditor(named: "Create Key Sequence")
    }

    /// Opens the new-macro editor through whichever entry point this state has:
    /// the toolbar menu when macros exist, the empty-state button when none do.
    /// Both are waited for together, so the live path is never taxed by the
    /// other one's timeout.
    private func openEditor(named name: String) -> Bool {
        let addMenu = app.buttons["Add Macro"]
        let emptyStateButton = app.buttons[name]
        waitForAny([addMenu, emptyStateButton], timeout: UITiming.launch)

        if addMenu.exists {
            clickWhenReady(addMenu)
            let menuItem = app.menuItems[name]
            guard menuItem.waitForExistence(timeout: UITiming.element) else { return false }
            menuItem.click()
        } else {
            guard emptyStateButton.exists else { return false }
            clickWhenReady(emptyStateButton)
        }

        return app.textFields["Macro Name Field"].waitForExistence(timeout: UITiming.element)
    }
}
