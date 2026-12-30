import Foundation
import PDFKit

// MARK: - Markdown Exporter

struct MarkdownExporter {

    // MARK: - Export Options

    struct Options {
        var includePageBreaks: Bool = true
        var includeHeaders: Bool = true
        var headerLevel: Int = 1  // 1 = #, 2 = ##, etc.
        var includeMetadata: Bool = true
        var imagePlaceholder: Bool = true  // Add [Image] placeholders

        static let `default` = Options()
    }

    // MARK: - Export PDF to Markdown

    static func export(document: PDFDocument, options: Options = .default) -> String {
        var markdown = ""

        // Add metadata header if requested
        if options.includeMetadata {
            markdown += generateMetadataHeader(document: document, options: options)
        }

        // Process each page
        for i in 0..<document.pageCount {
            guard let page = document.page(at: i) else { continue }

            // Add page header
            if options.includeHeaders {
                let headerPrefix = String(repeating: "#", count: options.headerLevel + 1)
                markdown += "\n\(headerPrefix) Page \(i + 1)\n\n"
            }

            // Extract and process text
            if let pageText = page.string {
                let processedText = MarkdownText.processText(pageText)
                markdown += processedText
                markdown += "\n"
            }

            // Add page break marker
            if options.includePageBreaks && i < document.pageCount - 1 {
                markdown += "\n---\n"
            }
        }

        return markdown
    }

    // MARK: - Export Single Page

    static func exportPage(page: PDFPage, pageNumber: Int, options: Options = .default) -> String {
        var markdown = ""

        // Add page header
        if options.includeHeaders {
            let headerPrefix = String(repeating: "#", count: options.headerLevel)
            markdown += "\(headerPrefix) Page \(pageNumber)\n\n"
        }

        // Extract and process text
        if let pageText = page.string {
            let processedText = MarkdownText.processText(pageText)
            markdown += processedText
        }

        return markdown
    }

    // MARK: - Generate Metadata Header

    private static func generateMetadataHeader(document: PDFDocument, options: Options) -> String {
        var header = "---\n"

        if let attrs = document.documentAttributes {
            if let title = attrs[PDFDocumentAttribute.titleAttribute] as? String, !title.isEmpty {
                header += "title: \"\(MarkdownText.escapeYAML(title))\"\n"
            }
            if let author = attrs[PDFDocumentAttribute.authorAttribute] as? String, !author.isEmpty {
                header += "author: \"\(MarkdownText.escapeYAML(author))\"\n"
            }
            if let subject = attrs[PDFDocumentAttribute.subjectAttribute] as? String, !subject.isEmpty {
                header += "subject: \"\(MarkdownText.escapeYAML(subject))\"\n"
            }
            if let creationDate = attrs[PDFDocumentAttribute.creationDateAttribute] as? Date {
                header += "date: \"\(ISO8601DateFormatter().string(from: creationDate))\"\n"
            }
        }

        header += "pages: \(document.pageCount)\n"
        header += "---\n\n"

        return header
    }
}
