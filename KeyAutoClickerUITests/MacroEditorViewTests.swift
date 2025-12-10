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
        app.launchArguments = ["--uitesting", "--reset-state"]
        app.launch()
    }

    func testEditor_ElementsExist() {
        // 1. Navigate to Editor
        openNewMacroEditor()
        
        // 2. Verify all major inputs are visible
        XCTAssertTrue(app.textFields["Macro Name Field"].exists)
        XCTAssertTrue(app.textFields["Delay Field"].exists)
        XCTAssertTrue(app.buttons["Done"].exists)
        XCTAssertTrue(app.buttons["Cancel"].exists)
    }

    func testEditor_TimingSynchronization_UI() {
        // 1. Navigate to Editor
        openNewMacroEditor()
        
        // 2. Find Delay field
        let delayField = app.textFields["Delay Field"]
        XCTAssertTrue(delayField.waitForExistence(timeout: 2))
        
        // 3. Type "500"
        delayField.click()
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
        openNewMacroEditor()
        
        // 2. Click Cancel
        app.buttons["Cancel"].click()
        
        // 3. Verify Sheet is gone
        let editorTitle = app.staticTexts["New Auto Clicker"]
        let doesNotExist = NSPredicate(format: "exists == false")
        
        expectation(for: doesNotExist, evaluatedWith: editorTitle, handler: nil)
        waitForExpectations(timeout: 2.0, handler: nil)
    }

    // MARK: - Helper
    
    func openNewMacroEditor() {
        // Ensure we are at the main list
        let addMenu = app.buttons["Add Macro"]
        if addMenu.waitForExistence(timeout: 5) {
            addMenu.click()
            app.menuItems["Auto Clicker"].click()
        } else {
            // Fallback for "Empty State" buttons if your app has them
            let emptyStateButton = app.buttons["Auto Clicker"]
            if emptyStateButton.exists {
                emptyStateButton.click()
            }
        }
    }
}
