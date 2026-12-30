#if canImport(PDFKit)
import Foundation
import PDFKit
import Testing
@testable import ChePDFMCP

@MainActor
struct PDFOutputTests {
    @Test func testInvalidRangeCreatesNoOutputAndValidSplitPreservesOrder() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let source = root.appendingPathComponent("source.pdf")
        let target = root.appendingPathComponent("parts")
        let pdf = PDFDocument()
        for width in [300, 400, 500] {
            let page = PDFPage()
            page.setBounds(CGRect(x: 0, y: 0, width: CGFloat(width), height: 600), for: .mediaBox)
            pdf.insert(page, at: pdf.pageCount)
        }
        #expect(pdf.write(to: source))
        let server = PDFMCPServer()
        do {
            _ = try await server.executeToolTask(name: "pdf_split", args: [
                "path": .string(source.path), "output_directory": .string(target.path),
                "split_method": .string("ranges:1-2,3-2")
            ])
            Issue.record("Invalid last range was ignored")
        } catch PDFError.invalidPageRange { }
        #expect(!FileManager.default.fileExists(atPath: target.path))

        _ = try await server.executeToolTask(name: "pdf_split", args: [
            "path": .string(source.path), "output_directory": .string(target.path),
            "split_method": .string("ranges:3,1-2")
        ])
        let first = try #require(PDFDocument(url: target.appendingPathComponent("split_part_1.pdf")))
        let second = try #require(PDFDocument(url: target.appendingPathComponent("split_part_2.pdf")))
        #expect(first.pageCount == 1)
        #expect(first.page(at: 0)?.bounds(for: .mediaBox).width == 500)
        #expect(second.pageCount == 2)
        #expect(second.page(at: 0)?.bounds(for: .mediaBox).width == 300)
    }

    @Test func testBadParametersFailBeforeOpeningAnyDocument() async throws {
        let server = PDFMCPServer()
        for angle in [90.5, 1e100] {
            do {
                _ = try await server.executeToolTask(name: "pdf_rotate_pages", args: [
                    "path": .string("missing.pdf"), "output_path": .string("unused.pdf"),
                    "pages": .string("all"), "angle": .double(angle)
                ])
                Issue.record("Invalid angle was accepted")
            } catch PDFError.invalidParameter(let key, _) { #expect(key == "angle") }
        }
        for opacity in [-0.5, 1.1] {
            do {
                _ = try await server.executeToolTask(name: "pdf_add_watermark", args: [
                    "path": .string("missing.pdf"), "output_path": .string("unused.pdf"),
                    "text": .string("Test"), "opacity": .double(opacity)
                ])
                Issue.record("Invalid opacity was accepted")
            } catch PDFError.invalidParameter(let key, _) { #expect(key == "opacity") }
        }
    }
}
#endif
