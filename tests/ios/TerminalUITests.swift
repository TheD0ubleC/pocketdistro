import XCTest

@MainActor
final class TerminalUITests: XCTestCase {
    private let app = XCUIApplication()

    private func launch(language: String, locale: String) {
        continueAfterFailure = false
        app.launchArguments = ["-AppleLanguages", "(\(language))", "-AppleLocale", locale, "-cursorBlink", "NO"]
        if language == "en" { app.launchArguments += ["-keyBarHomeEnd", "NO"] }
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

    func testTerminalEditingAndClipboard() {
        launch(language: "en", locale: "en_US")
        XCTAssertTrue(app.buttons["gearshape"].waitForExistence(timeout: 90))
        showKeyboard(paste: "Paste", toggle: "Show or hide the keyboard")
        app.typeText("=1234567890")
        app.buttons["Left arrow"].press(forDuration: 2)
        app.typeText("v\nv=${v}.")
        app.buttons["Left arrow"].tap()
        app.typeText("X\necho RESULT=$v\n")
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

    func testChineseToolbarSettings() {
        for (language, locale, settings, pin, done, paste, keyboard) in [
            ("zh-Hans", "zh_CN", "设置", "显示 Home 和 End 键", "完成", "粘贴", "显示或收起键盘"),
            ("zh-Hant", "zh_TW", "設定", "顯示 Home 與 End 鍵", "完成", "貼上", "顯示或收起鍵盤")
        ] {
            launch(language: language, locale: locale)
            let settingsButton = app.buttons["gearshape"]
            XCTAssertTrue(settingsButton.waitForExistence(timeout: 90))
            XCTAssertEqual(settingsButton.label, settings)
            settingsButton.tap()
            let toggle = app.switches[pin]
            XCTAssertTrue(toggle.waitForExistence(timeout: 5))
            if toggle.value as? String != "1" {
                toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
            }
            XCTAssertEqual(toggle.value as? String, "1")
            app.buttons[done].tap()
            showKeyboard(paste: paste, toggle: keyboard)
            XCTAssertTrue(app.buttons["Home"].exists)
            XCTAssertTrue(app.buttons["End"].exists)
            app.terminate()
        }
    }
}
