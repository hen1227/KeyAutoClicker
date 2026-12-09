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
        XCTAssertTrue(delayField.waitForExistence(timeout: 2))
        
        // 3. Type "500"
        delayField.click()
        delayField.doubleClick()
        delayField.typeKey("a", modifierFlags: .command) // Select All
        delayField.typeText("500")
        
        // 4. Hit Enter to confirm (trigger onSubmit)
        delayField.typeKey(.return, modifierFlags: [])
        
        // 5. VISUAL CHECK: Does the CPS field now say "2.00"?
        // We find the text field that contains the value "2.00"
        let cpsField = app.textFields.containing(NSPredicate(format: "value == '2.00'")).firstMatch
        
        XCTAssertTrue(cpsField.exists, "Entering 500ms delay should visually update CPS field to 2.00")
    }

    func testEditor_CancelButton_DismissesSheet() {
        // 1. Navigate to Editor
        XCTAssertTrue(openNewMacroEditor())
        
        // 2. Click Cancel
        app.buttons["Cancel"].click()
        
        // 3. Verify Sheet is gone
        let doneButton = app.buttons["Done"]
        let doesNotExist = NSPredicate(format: "exists == false")
        
        expectation(for: doesNotExist, evaluatedWith: doneButton, handler: nil)
        waitForExpectations(timeout: 2.0, handler: nil)
    }

    func testKeySequenceEditor_IntegratedControlsExist() {
        XCTAssertTrue(openNewKeySequenceEditor())

        XCTAssertTrue(app.otherElements["Sequence Timeline"].exists == false)
        XCTAssertTrue(app.buttons["Record Sequence"].exists)
        XCTAssertTrue(app.buttons["Add Sequence Key"].exists)
        XCTAssertTrue(app.buttons["Preview Sequence"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["Sequence Timing Section"].exists)
        XCTAssertTrue(app.buttons["Done"].exists)
    }

    // MARK: - Helper
    
    @discardableResult
    func openNewMacroEditor() -> Bool {
        // Ensure we are at the main list
        let addMenu = app.buttons["Add Macro"]
        if addMenu.waitForExistence(timeout: 5) {
            addMenu.click()
            let createAutoClicker = app.menuItems["Create Auto Clicker"]
            if createAutoClicker.waitForExistence(timeout: 2) {
                createAutoClicker.click()
            }
        } else {
            // Fallback for "Empty State" buttons if your app has them
            let emptyStateButton = app.buttons["Create Auto Clicker"]
            if emptyStateButton.waitForExistence(timeout: 2) {
                emptyStateButton.click()
            }
        }

        return app.textFields["Macro Name Field"].waitForExistence(timeout: 3)
    }

    @discardableResult
    func openNewKeySequenceEditor() -> Bool {
        let addMenu = app.buttons["Add Macro"]
        if addMenu.waitForExistence(timeout: 5) {
            addMenu.click()
            let createSequence = app.menuItems["Create Key Sequence"]
            guard createSequence.waitForExistence(timeout: 2) else { return false }
            createSequence.click()
        } else {
            let emptyStateButton = app.buttons["Create Key Sequence"]
            guard emptyStateButton.waitForExistence(timeout: 2) else { return false }
            emptyStateButton.click()
        }

        return app.textFields["Macro Name Field"].waitForExistence(timeout: 3)
    }
}
