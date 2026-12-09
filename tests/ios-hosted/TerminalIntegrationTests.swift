import UIKit
import XCTest
@testable import LxTerm

@MainActor
final class TerminalIntegrationTests: XCTestCase {
    private func waitUntil(_ predicate: () -> Bool) async throws {
        let end = Date().addingTimeInterval(60)
        while !predicate() {
            guard Date() < end else { throw WaitError.timedOut }
            try await Task.sleep(nanoseconds: 100_000_000)
        }
    }

    private enum WaitError: Error { case timedOut }

    func testClipboardAndNavigationInDebian() async throws {
        try await waitUntil { Store.shared?.current?.handle != nil }
        let session = try XCTUnwrap(Store.shared?.current)
        let view = session.view
        try await waitUntil { view.window != nil }
        if !view.isFirstResponder { XCTAssertTrue(view.becomeFirstResponder()) }
        session.sendKeys(Array("printf 'READY-%s\\n' terminal\r".utf8))
        try await waitUntil { session.tail(8192).contains("READY-terminal") }
        let bar = try XCTUnwrap(view.inputAccessoryView as? KeyBar)
        let paste = try XCTUnwrap(bar.subviews.compactMap { $0 as? UIButton }.first { $0.menu != nil })

        // Use the actual accessory action, readline and the PTY. The result only occurs
        // in the shell's output when both cursor movements and the literal paste worked.
        session.sendKeys(Array("v='ab'".utf8))
        session.sendCursorKey(.home)
        session.sendKeys(Array("x".utf8))
        session.sendCursorKey(.end)
        session.sendCursorKey(.left)
        UIPasteboard.general.string = "“中文”—"
        paste.sendActions(for: .primaryActionTriggered)
        session.sendKeys(Array("\rprintf 'RESULT=%s\\n' \"$xv\"\r".utf8))
        let expected = "RESULT=ab“中文”—"
        try await waitUntil { session.tail(8192).contains(expected) }
        try await waitUntil {
            view.selectAll(nil)
            return view.getSelection()?.contains(expected) == true
        }
        view.copy(nil)
        XCTAssertTrue(UIPasteboard.general.string?.contains(expected) == true)
        XCTAssertNil(view.getSelection())
    }

    func testKeyBarPreferencesAndCursorModes() throws {
        let defaults = UserDefaults.standard
        let home = defaults.object(forKey: "keyBarHomeEnd"), symbols = defaults.object(forKey: "keyBarSymbols")
        let stacked = defaults.object(forKey: "keyBarStacked")
        defer {
            defaults.set(stacked, forKey: "keyBarStacked")
            defaults.set(home, forKey: "keyBarHomeEnd")
            defaults.set(symbols, forKey: "keyBarSymbols")
            NotificationCenter.default.post(name: .lxKeyBarLayoutChanged, object: nil)
        }
        defaults.removeObject(forKey: "keyBarStacked")
        defaults.removeObject(forKey: "keyBarHomeEnd")
        defaults.removeObject(forKey: "keyBarSymbols")
        let session = Session()
        let bar = KeyBar(session: session)
        let scroll = try XCTUnwrap(bar.subviews.compactMap { $0 as? UIScrollView }.first)
        let stack = try XCTUnwrap(scroll.subviews.compactMap { $0 as? UIStackView }.first)
        func keys() -> [String] { stack.arrangedSubviews.filter { !$0.isHidden }.compactMap(\.accessibilityLabel) }
        XCTAssertFalse(keys().contains("Home"))
        XCTAssertTrue(keys().contains("/"))
        defaults.set(true, forKey: "keyBarHomeEnd")
        defaults.set(false, forKey: "keyBarSymbols")
        NotificationCenter.default.post(name: .lxKeyBarLayoutChanged, object: nil)
        XCTAssertEqual(Array(keys().prefix(5)), ["Esc", "Control", "Tab", "Home", "End"])
        XCTAssertFalse(keys().contains("/"))
        let singleRowKeys = keys()
        let extraScroll = try XCTUnwrap(bar.subviews.compactMap { $0 as? UIScrollView }.first { $0 !== scroll })
        let extraStack = try XCTUnwrap(extraScroll.subviews.compactMap { $0 as? UIStackView }.first)
        let singleHeight = bar.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize).height
        XCTAssertTrue(extraScroll.isHidden)
        defaults.set(true, forKey: "keyBarStacked")
        NotificationCenter.default.post(name: .lxKeyBarLayoutChanged, object: nil)
        XCTAssertFalse(extraScroll.isHidden)
        XCTAssertEqual(bar.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize).height, 2 * singleHeight)
        XCTAssertFalse(keys().contains("^C"))
        XCTAssertEqual(extraStack.arrangedSubviews.filter { !$0.isHidden }.compactMap(\.accessibilityLabel),
                       ["^C", "^D", String(localized: "Function keys")])
        defaults.set(false, forKey: "keyBarStacked")
        NotificationCenter.default.post(name: .lxKeyBarLayoutChanged, object: nil)
        XCTAssertTrue(extraScroll.isHidden)
        XCTAssertEqual(bar.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize).height, singleHeight)
        XCTAssertEqual(keys(), singleRowKeys)
        for (key, suffix) in [(CursorKey.up,"A"), (.down,"B"), (.left,"D"), (.right,"C"), (.home,"H"), (.end,"F")] {
            XCTAssertEqual(key.bytes(application: false), Array(("\u{1b}[" + suffix).utf8))
            XCTAssertEqual(key.bytes(application: true), Array(("\u{1b}O" + suffix).utf8))
        }
    }

    func testChineseResourcesInAppBundle() throws {
        for (locale, settings, paste) in [("zh-Hans", "设置", "粘贴"), ("zh-Hant", "設定", "貼上")] {
            let url = try XCTUnwrap(Bundle.main.url(forResource: locale, withExtension: "lproj"))
            let bundle = try XCTUnwrap(Bundle(url: url))
            XCTAssertEqual(bundle.localizedString(forKey: "Settings", value: nil, table: nil), settings)
            XCTAssertEqual(bundle.localizedString(forKey: "Paste", value: nil, table: nil), paste)
            let prompt = bundle.localizedString(forKey: "NSLocalNetworkUsageDescription", value: nil, table: "InfoPlist")
            XCTAssertTrue(prompt.contains("ssh"))
        }
    }
}
