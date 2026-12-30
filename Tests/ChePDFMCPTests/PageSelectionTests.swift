import XCTest
@testable import ChePDFMCP

final class PageSelectionTests: XCTestCase {
    func testOverlappingPagesAppearOnceInDocumentOrder() throws {
        let selected = try PageSelection.indices("5, 1, 2 - 3, 2, 5-5", pageCount: 5)
        XCTAssertEqual(Array(selected), [0, 1, 2, 4])
    }

    func testAllIsExplicitlyOptedInto() throws {
        XCTAssertEqual(Array(try PageSelection.indices(" ALL ", pageCount: 3, allowAll: true)), [0, 1, 2])
        XCTAssertThrowsError(try PageSelection.indices("all", pageCount: 3))
        XCTAssertThrowsError(try PageSelection.indices("1,all", pageCount: 3, allowAll: true))
    }

    func testReversedAndOversizedRangesFailBeforeExpansion() {
        for spec in ["5-2", "1-\(Int.max)", "1-\(Int.max)0", "1-6", "0-2", "1,6"] {
            XCTAssertThrowsError(try PageSelection.indices(spec, pageCount: 5), spec) { error in
                guard case PDFError.invalidPageRange = error else { return XCTFail("\(error)") }
            }
        }
    }

    func testMalformedSelectionsNeverReturnPartialResults() {
        for spec in ["", " ", "1,", ",1", "1,,3", "1,foo", "-1", "2-", "1-2-3", "1.5"] {
            XCTAssertThrowsError(try PageSelection.indices(spec, pageCount: 5), spec)
        }
    }

    func testEmptyDocumentsDoNotSucceedAsNoOps() {
        XCTAssertThrowsError(try PageSelection.indices("all", pageCount: 0, allowAll: true))
        XCTAssertThrowsError(try PageSelection.indices("1", pageCount: 0))
        XCTAssertThrowsError(try PDFSplitPlan(method: "each", pageCount: 0))
    }

    func testSplitPreservesRangeOrderAndOverlaps() throws {
        let plan = try PDFSplitPlan(method: "ranges:5, 1-3, 3-4, 5", pageCount: 5)
        XCTAssertEqual(plan.name, "part")
        XCTAssertEqual(plan.groups, [4..<5, 0..<3, 2..<4, 4..<5])
    }

    func testInvalidLastGroupRejectsEntireSplit() {
        for method in ["ranges:1-2,4-3", "ranges:1-2,3-6", "ranges:1-2,", "ranges:", "count:0", "count:-1", "count:abc", "other"] {
            XCTAssertThrowsError(try PDFSplitPlan(method: method, pageCount: 5), method)
        }
    }

    func testSplitModesRetainNamingAndRemainder() throws {
        let each = try PDFSplitPlan(method: "each", pageCount: 2)
        XCTAssertEqual(each.name, "page")
        XCTAssertEqual(each.groups, [0..<1, 1..<2])
        let count = try PDFSplitPlan(method: "count:2", pageCount: 5)
        XCTAssertEqual(count.name, "part")
        XCTAssertEqual(count.groups, [0..<2, 2..<4, 4..<5])
        XCTAssertEqual(try PDFSplitPlan(method: "count:\(Int.max)", pageCount: 3).groups, [0..<3])
    }
}
