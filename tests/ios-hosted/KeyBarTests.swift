import UIKit
import XCTest
@testable import LxTerm

@MainActor
final class KeyBarTests: XCTestCase {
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
        let terminal = session.view
        func bar() throws -> KeyBar { try XCTUnwrap(terminal.inputAccessoryView as? KeyBar) }
        func rows() throws -> [[String]] {
            try bar().subviews.compactMap { $0 as? UIScrollView }.map { row in
                let stack = try XCTUnwrap(row.subviews.compactMap { $0 as? UIStackView }.first)
                return stack.arrangedSubviews.filter { !$0.isHidden }.compactMap(\.accessibilityLabel)
            }
        }
        let initialRows = try rows()
        XCTAssertEqual(initialRows.count, 1)
        XCTAssertFalse(initialRows[0].contains("Home"))
        XCTAssertTrue(initialRows[0].contains("/"))
        let singleHeight = try bar().systemLayoutSizeFitting(UIView.layoutFittingCompressedSize).height
        defaults.set(true, forKey: "keyBarHomeEnd")
        defaults.set(false, forKey: "keyBarSymbols")
        NotificationCenter.default.post(name: .lxKeyBarLayoutChanged, object: nil)
        let singleRow = try XCTUnwrap(rows().first)
        XCTAssertEqual(Array(singleRow.prefix(5)), ["Esc", "Control", "Tab", "Home", "End"])
        XCTAssertFalse(singleRow.contains("/"))
        defaults.set(true, forKey: "keyBarStacked")
        NotificationCenter.default.post(name: .lxKeyBarLayoutChanged, object: nil)
        let stackedRows = try rows()
        XCTAssertEqual(stackedRows.count, 2)
        XCTAssertEqual(try bar().systemLayoutSizeFitting(UIView.layoutFittingCompressedSize).height, 2 * singleHeight)
        XCTAssertEqual(stackedRows.flatMap { $0 }, singleRow)
        XCTAssertEqual(stackedRows.last, ["^C", "^D", String(localized: "Function keys")])
        defaults.set(false, forKey: "keyBarStacked")
        NotificationCenter.default.post(name: .lxKeyBarLayoutChanged, object: nil)
        XCTAssertEqual(try rows(), [singleRow])
        XCTAssertEqual(try bar().systemLayoutSizeFitting(UIView.layoutFittingCompressedSize).height, singleHeight)
        for (key, suffix) in [(CursorKey.up,"A"), (.down,"B"), (.left,"D"), (.right,"C"), (.home,"H"), (.end,"F")] {
            XCTAssertEqual(key.bytes(application: false), Array(("\u{1b}[" + suffix).utf8))
            XCTAssertEqual(key.bytes(application: true), Array(("\u{1b}O" + suffix).utf8))
        }
    }
}
