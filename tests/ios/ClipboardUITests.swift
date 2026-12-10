import XCTest

@MainActor
final class ClipboardUITests: XCTestCase {
    private let app = XCUIApplication()

    private func launch(language: String, locale: String) {
        continueAfterFailure = false
        app.launchArguments = ["-AppleLanguages", "(\(language))", "-AppleLocale", locale, "-cursorBlink", "NO"]
        app.launch()
    }

    private func showKeyboard(paste: String, toggle: String) {
        if !app.buttons[paste].waitForExistence(timeout: 3) {
            app.buttons[toggle].tap()
        }
        XCTAssertTrue(app.buttons[paste].waitForExistence(timeout: 5))
    }

    // Search the shell's actual output, then copy the matching line from the results.
    private func copyOutput(_ text: String) {
        app.buttons["More"].tap()
        app.buttons["magnifyingglass"].tap()
        let search = app.searchFields.firstMatch
        search.tap()
        search.typeText(text)
        let match = app.buttons[text].firstMatch
        XCTAssertTrue(match.waitForExistence(timeout: 5))
        match.tap()
        // The search field takes over the navigation bar while editing.
        if !app.buttons["Done"].exists { app.buttons["Close"].tap() }
        app.buttons["Done"].tap()
        showKeyboard(paste: "Paste", toggle: "Show or hide the keyboard")
    }

    func testPasteAndCopyFromTheKeyBar() {
        launch(language: "en", locale: "en_US")
        XCTAssertTrue(app.buttons["gearshape"].waitForExistence(timeout: 90))
        showKeyboard(paste: "Paste", toggle: "Show or hide the keyboard")
        app.typeText("v=1234567890X.\necho RESULT=$v\n")
        copyOutput("RESULT=1234567890X.")
        // The copied line is a shell assignment. Paste it, execute it, and inspect its value.
        app.buttons["Paste"].tap()
        app.typeText("\necho PASTED=$RESULT\n")
        copyOutput("PASTED=1234567890X.")
        let paste = app.buttons["Paste"]
        paste.press(forDuration: 0.8)
        app.buttons["Select All Output"].tap()
        paste.press(forDuration: 0.8)
        XCTAssertTrue(app.buttons["Copy Selection"].isEnabled)
        app.buttons["Copy Selection"].tap()
    }
}
