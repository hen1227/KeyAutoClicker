//
//  UITestSupport.swift
//  KeyAutoClickerUITests
//

import XCTest

/// Shared timing budgets for the UI tests.
///
/// Sheets animate, menus pop, and `MacroListView` reflows when the asynchronous
/// accessibility check lands. The original 2–5 second budgets passed on an idle
/// Mac and flaked whenever the unit bundle ran alongside the UI bundle, which is
/// exactly what `xcodebuild test` does. `waitForExistence` returns as soon as the
/// element shows up, so a generous ceiling costs nothing on the passing path.
enum UITiming {
    /// Waiting for the app's first window after launch.
    static let launch: TimeInterval = 30
    /// Waiting for anything inside an already-running app.
    static let element: TimeInterval = 15
}

extension XCTestCase {
    /// Waits until at least one of `elements` exists.
    ///
    /// Use this to pick between alternative entry points. Giving the first one a
    /// long `waitForExistence` and falling through to the second costs the whole
    /// timeout on every run where the second is the live path.
    @discardableResult
    func waitForAny(
        _ elements: [XCUIElement],
        timeout: TimeInterval = UITiming.element
    ) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        repeat {
            if elements.contains(where: { $0.exists }) { return true }
            // Doubles as the pause between polls, and keeps the run loop served.
            _ = elements[0].waitForExistence(timeout: 0.25)
        } while Date() < deadline
        return elements.contains { $0.exists }
    }

    /// Waits for `element` to exist *and* to be hittable, then clicks it.
    ///
    /// `waitForExistence` alone is not enough: an element can exist while its
    /// sheet is still animating in, or while the list behind it reflows. That
    /// gap produced both "No matches found" and "Unable to find hit point"
    /// failures in this bundle.
    func clickWhenReady(
        _ element: XCUIElement,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        XCTAssertTrue(
            element.waitForExistence(timeout: UITiming.element),
            "Element never appeared",
            file: file,
            line: line
        )
        // Only fall back to predicate polling when it is actually needed; each
        // evaluation costs a full accessibility snapshot of the app.
        if !element.isHittable {
            expectation(for: NSPredicate(format: "isHittable == true"), evaluatedWith: element)
            waitForExpectations(timeout: UITiming.element)
        }
        element.click()
    }
}
