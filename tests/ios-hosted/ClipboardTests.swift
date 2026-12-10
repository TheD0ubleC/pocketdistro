import UIKit
import XCTest
@testable import LxTerm

@MainActor
final class ClipboardTests: XCTestCase {
    private func waitUntil(_ predicate: () -> Bool) async throws {
        let end = Date().addingTimeInterval(60)
        while !predicate() {
            guard Date() < end else { throw WaitError.timedOut }
            try await Task.sleep(nanoseconds: 100_000_000)
        }
    }

    private enum WaitError: Error { case timedOut }

    func testPastePreservesTextAndSelectionCanBeCopied() async throws {
        try await waitUntil { Store.shared?.current?.handle != nil }
        let session = try XCTUnwrap(Store.shared?.current)
        let view = session.view
        try await waitUntil { view.window != nil }
        if !view.isFirstResponder { XCTAssertTrue(view.becomeFirstResponder()) }
        session.sendKeys(Array("printf 'READY-%s\\n' terminal\r".utf8))
        try await waitUntil { session.tail(8192).contains("READY-terminal") }
        let bar = try XCTUnwrap(view.inputAccessoryView as? KeyBar)
        let paste = try XCTUnwrap(bar.subviews.compactMap { $0 as? UIButton }.first { $0.menu != nil })

        session.sendKeys(Array("v='ab".utf8))
        UIPasteboard.general.string = "“中文”—"
        paste.sendActions(for: .primaryActionTriggered)
        session.sendKeys(Array("'\rprintf 'RESULT=%s\\n' \"$v\"\r".utf8))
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
}
