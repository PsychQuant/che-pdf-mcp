import XCTest
@testable import ChePDFMCP

final class MarkdownTextTests: XCTestCase {
    func testCaselessTextAndNumbersRemainProse() {
        for text in ["這是一句 中文敘述", "研究 APA 方法", "３ １２", "2025 2026", "RESULTS!"] {
            XCTAssertEqual(MarkdownText.processText(text), text)
        }
    }

    func testBulletsTakePrecedenceOverHeadingHeuristics() {
        let text = "• APA AND DNA\r\n● 中文 段落\r- PRESERVE CASE\n* REF TWO"
        XCTAssertEqual(MarkdownText.processText(text), "- APA AND DNA\n- 中文 段落\n- PRESERVE CASE\n* REF TWO")
    }

    func testHeadingKeepsAcronyms() {
        XCTAssertEqual(MarkdownText.processText("APA AND DNA"), "### APA AND DNA")
    }

    func testMetadataCanRoundTripWithoutExtraLines() throws {
        let original = "A\\B \"中文\"\r\n---\t\u{0}\u{85}\u{2028}\u{2029}📄"
        let quoted = "\"" + MarkdownText.escapeYAML(original) + "\""
        XCTAssertFalse(quoted.contains(where: \.isNewline))
        XCTAssertEqual(try JSONDecoder().decode(String.self, from: Data(quoted.utf8)), original)
    }
}
