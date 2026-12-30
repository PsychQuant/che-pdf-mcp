import Foundation

enum MarkdownText {
    // MARK: - Text Processing

    static func processText(_ text: String) -> String {
        var processed = text

        // Normalize line breaks
        processed = processed.replacingOccurrences(of: "\r\n", with: "\n")
        processed = processed.replacingOccurrences(of: "\r", with: "\n")

        // Convert multiple blank lines to double newline
        let multipleNewlinePattern = try? NSRegularExpression(pattern: "\n{3,}", options: [])
        if let regex = multipleNewlinePattern {
            processed = regex.stringByReplacingMatches(
                in: processed,
                options: [],
                range: NSRange(processed.startIndex..., in: processed),
                withTemplate: "\n\n"
            )
        }

        // Detect and format potential headers (lines in ALL CAPS with few words)
        processed = detectAndFormatHeaders(processed)

        // Detect and format bullet points
        processed = formatBulletPoints(processed)

        return processed.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Header Detection

    private static func detectAndFormatHeaders(_ text: String) -> String {
        let lines = text.components(separatedBy: "\n")
        var result: [String] = []

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            // Uncased scripts, page numbers and bullet lines are not
            // evidence of an all-caps heading. Preserve acronyms verbatim.
            if (3..<60).contains(trimmed.count),
               trimmed.first?.isUppercase == true,
               trimmed.contains(" "),
               !trimmed.contains(where: { $0.isLetter && !$0.isUppercase }),
               let last = trimmed.last, !".!?。！？".contains(last) {
                result.append("\n### \(trimmed)\n")
            } else {
                result.append(line)
            }
        }

        return result.joined(separator: "\n")
    }

    // MARK: - Bullet Point Detection

    private static func formatBulletPoints(_ text: String) -> String {
        let lines = text.components(separatedBy: "\n")
        var result: [String] = []

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            // Check for common bullet patterns
            if trimmed.hasPrefix("• ") ||
               trimmed.hasPrefix("● ") ||
               trimmed.hasPrefix("○ ") ||
               trimmed.hasPrefix("◦ ") ||
               trimmed.hasPrefix("▪ ") ||
               trimmed.hasPrefix("▸ ") {
                // Convert to markdown bullet
                let content = String(trimmed.dropFirst(2))
                result.append("- \(content)")
            } else {
                result.append(line)
            }
        }

        return result.joined(separator: "\n")
    }

    /// Escape the contents of a double-quoted YAML scalar without
    /// interpreting literal backslashes or creating extra metadata lines.
    static func escapeYAML(_ text: String) -> String {
        var result = ""
        for scalar in text.unicodeScalars {
            switch scalar.value {
            case 0x22: result += "\\\""
            case 0x5C: result += "\\\\"
            case 0...0x1F, 0x7F...0x9F, 0x2028, 0x2029, 0xFFFE, 0xFFFF:
                result += String(format: "\\u%04X", scalar.value)
            default: result.unicodeScalars.append(scalar)
            }
        }
        return result
    }
}
