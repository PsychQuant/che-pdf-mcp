import Foundation

/// Parse one-based, inclusive page numbers before any output is created.
/// Keep the source order of groups for split, but deduplicate individual
/// pages in document order for extract, rotate and watermark.
enum PageSelection {
    static func indices(_ spec: String, pageCount: Int, allowAll: Bool = false) throws -> IndexSet {
        if allowAll, spec.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == "all" {
            guard pageCount > 0 else { throw PDFError.invalidPageRange("Document has no pages") }
            return IndexSet(integersIn: 0..<pageCount)
        }
        var indices = IndexSet()
        for range in try ranges(spec, pageCount: pageCount) {
            indices.insert(integersIn: range)
        }
        return indices
    }

    static func ranges(_ spec: String, pageCount: Int) throws -> [Range<Int>] {
        guard pageCount > 0 else { throw PDFError.invalidPageRange("Document has no pages") }
        return try spec.components(separatedBy: ",").map { part in
            let ends = part.components(separatedBy: "-").map {
                $0.trimmingCharacters(in: .whitespacesAndNewlines)
            }
            guard ends.count <= 2, let first = Int(ends[0]), let last = Int(ends[ends.count - 1]),
                  first >= 1, first <= last, last <= pageCount else {
                throw PDFError.invalidPageRange("Expected a page or ascending range within 1-\(pageCount), got '\(part)'")
            }
            return (first - 1)..<last
        }
    }
}

struct PDFSplitPlan {
    let name: String
    let groups: [Range<Int>]

    init(method: String, pageCount: Int) throws {
        guard pageCount > 0 else { throw PDFError.invalidPageRange("Document has no pages") }
        if method.hasPrefix("ranges:") {
            name = "part"
            groups = try PageSelection.ranges(String(method.dropFirst("ranges:".count)), pageCount: pageCount)
            return
        }

        let size: Int
        if method == "each" {
            name = "page"
            size = 1
        } else if method.hasPrefix("count:") {
            guard let count = Int(method.dropFirst("count:".count)), count > 0 else {
                throw PDFError.invalidParameter("split_method", "invalid count value")
            }
            name = "part"
            size = count
        } else {
            throw PDFError.invalidParameter("split_method", "must be 'each', 'count:N', or 'ranges:1-3,4-6'")
        }

        var parts = [Range<Int>]()
        var start = 0
        while start < pageCount {
            let end = start + min(size, pageCount - start)
            parts.append(start..<end)
            start = end
        }
        groups = parts
    }
}
