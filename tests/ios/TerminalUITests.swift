import XCTest

@MainActor
final class TerminalUITests: XCTestCase {
    private let app = XCUIApplication()

    private func launch(language: String, locale: String) {
        continueAfterFailure = false
        app.launchArguments = ["-AppleLanguages", "(\(language))", "-AppleLocale", locale, "-cursorBlink", "NO"]
        if language == "en" { app.launchArguments += ["-keyBarHomeEnd", "NO", "-keyBarStacked", "NO"] }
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
        executionTimeAllowance = 300   // Launch the app and configure the real keyboard in both languages.
        for (language, locale, settings, pin, stackedLabel, done, paste, hide, keyboard) in [
            ("zh-Hans", "zh_CN", "设置", "显示 Home 和 End 键", "双层工具栏", "完成", "粘贴", "收起键盘", "显示或收起键盘"),
            ("zh-Hant", "zh_TW", "設定", "顯示 Home 與 End 鍵", "雙層工具列", "完成", "貼上", "收起鍵盤", "顯示或收起鍵盤")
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
            let stacked = app.switches[stackedLabel]
            let enableStacking = language == "zh-Hans"
            // The second launch should retain the two-row preference from the first.
            if !enableStacking { XCTAssertEqual(stacked.value as? String, "1") }
            if stacked.value as? String != (enableStacking ? "1" : "0") {
                stacked.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
            }
            XCTAssertEqual(stacked.value as? String, enableStacking ? "1" : "0")
            app.buttons[done].tap()
            showKeyboard(paste: paste, toggle: keyboard)
            XCTAssertTrue(app.buttons["Home"].exists)
            XCTAssertTrue(app.buttons["End"].exists)
            let top = app.buttons[paste].frame.midY
            XCTAssertTrue(app.buttons["Esc"].isHittable)
            XCTAssertTrue(app.buttons[hide].isHittable, app.debugDescription)
            if enableStacking {
                XCTAssertTrue(app.buttons["|"].isHittable)
                XCTAssertGreaterThan(app.buttons[hide].frame.midY - top, 30)
                XCTAssertEqual(app.buttons["Esc"].frame.midY, top, accuracy: 2)
                XCTAssertEqual(app.buttons["|"].frame.midY, app.buttons[hide].frame.midY, accuracy: 2)
            } else {
                XCTAssertEqual(app.buttons[hide].frame.midY, top, accuracy: 2)
            }
            app.terminate()
        }
    }
}
