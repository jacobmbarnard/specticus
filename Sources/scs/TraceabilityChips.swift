import Foundation

// MARK: - HTML demotion of owning traceability IDs to chips (#149 / #42)

/// Render presentation only: source Markdown keeps `## BR1: Title` (#31).
/// Built HTML shows the human title (plus outline numbers) with a subtle chip for the owning ID.
enum TraceabilityChips {
    struct HeadingParts: Equatable, Sendable {
        /// Leading outline prefix including trailing space, e.g. `"1.1. "`, or empty.
        var outlinePrefix: String
        /// Owning ID when present (`BR1`), else `nil`.
        var owningID: String?
        /// Human title without outline or owning ID.
        var titleText: String

        /// Visible heading text for HTML / TOC (outline + human title).
        var visibleHeadingText: String {
            outlinePrefix + titleText
        }
    }

    /// Split heading title text into outline, optional owning ID, and human title.
    static func parts(from headingText: String) -> HeadingParts {
        let text = headingText.trimmingCharacters(in: .whitespacesAndNewlines)
        var outlinePrefix = ""
        var rest = text
        if let range = text.range(of: #"^\d+(?:\.\d+)*\.\s+"#, options: .regularExpression) {
            outlinePrefix = String(text[range])
            rest = String(text[range.upperBound...])
        }

        if let (id, content) = IdsScanner.parseOwningID(from: rest) {
            return HeadingParts(
                outlinePrefix: outlinePrefix,
                owningID: id,
                titleText: content
            )
        }

        return HeadingParts(outlinePrefix: outlinePrefix, owningID: nil, titleText: rest)
    }

    /// Preferred HTML anchor for a heading: lowercase owning ID when present.
    static func preferredAnchorBase(from headingText: String) -> String {
        let p = parts(from: headingText)
        if let id = p.owningID {
            return id.lowercased()
        }
        return TableOfContents.slugify(p.visibleHeadingText)
    }

    /// Rewrite heading HTML: strip owning IDs from visible titles; emit chips below.
    /// Uses Swift `Regex` literals (not `NSRegularExpression`).
    static func demoteOwningIDs(in html: String) -> String {
        var output = ""
        var cursor = html.startIndex

        for match in html.matches(of: #/(?i)<h([1-6])(\s[^>]*)?>([\s\S]*?)<\/h([1-6])>/#) {
            let openLevel = String(match.output.1)
            let closeLevel = String(match.output.4)
            guard openLevel == closeLevel else { continue }

            output += html[cursor..<match.range.lowerBound]

            let attrs = match.output.2.map(String.init) ?? ""
            let inner = String(match.output.3)
            let plain = plainText(fromHTMLFragment: inner)
            let p = parts(from: plain)

            if let id = p.owningID {
                let visible = escapeHTML(p.visibleHeadingText)
                output += "<h\(openLevel)\(attrs)>\(visible)</h\(openLevel)>"
                output += renderChip(id: id)
            } else {
                output += html[match.range]
            }

            cursor = match.range.upperBound
        }

        output += html[cursor...]
        return output
    }

    /// Chip markup placed immediately after the heading (#42: below / subtitle-adjacent).
    static func renderChip(id: String) -> String {
        let escaped = escapeHTML(id)
        let attr = escapeHTMLAttribute(id)
        return """

        <p class="scs-id-chip" data-scs-id="\(attr)"><span class="scs-id">\(escaped)</span></p>
        """
    }

    // MARK: - Helpers

    private static func plainText(fromHTMLFragment html: String) -> String {
        let stripped = html.replacing(#/<[^>]+>/#, with: "")
        return decodeBasicEntities(stripped)
            .replacingOccurrences(of: "\u{00a0}", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func decodeBasicEntities(_ string: String) -> String {
        string
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&#39;", with: "'")
            .replacingOccurrences(of: "&lt;", with: "<")
            .replacingOccurrences(of: "&gt;", with: ">")
            .replacingOccurrences(of: "&amp;", with: "&")
    }

    private static func escapeHTML(_ string: String) -> String {
        string
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }

    private static func escapeHTMLAttribute(_ string: String) -> String {
        escapeHTML(string)
    }
}
