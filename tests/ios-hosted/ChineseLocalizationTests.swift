import UIKit
import XCTest
@testable import LxTerm

@MainActor
final class ChineseLocalizationTests: XCTestCase {
    func testChineseResourcesInAppBundle() throws {
        for (locale, settings, hide) in [("zh-Hans", "设置", "收起键盘"), ("zh-Hant", "設定", "收起鍵盤")] {
            let url = try XCTUnwrap(Bundle.main.url(forResource: locale, withExtension: "lproj"))
            let bundle = try XCTUnwrap(Bundle(url: url))
            XCTAssertEqual(bundle.localizedString(forKey: "Settings", value: nil, table: nil), settings)
            XCTAssertEqual(bundle.localizedString(forKey: "Hide keyboard", value: nil, table: nil), hide)
            let prompt = bundle.localizedString(forKey: "NSLocalNetworkUsageDescription", value: nil, table: "InfoPlist")
            XCTAssertTrue(prompt.contains("ssh"))
        }
    }
}
