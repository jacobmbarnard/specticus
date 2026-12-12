import Foundation

// MARK: - Hyperlinked table of contents (implements #12)

/// Builds a hyperlinked TOC and injects stable `id` anchors into generated heading HTML.
/// Works with hierarchical numbering from #4 (TOC shows the numbered title text).
/// Owning traceability IDs are stripped from TOC labels; anchors prefer the ID slug (#149 / #42).
enum TableOfContents {
    struct Heading: Equatable, Sendable {
        let level: Int
        let text: String
        /// Present when this heading is included in the TOC (`level <= maxLevel`).
        let id: String?
    }

    static let defaultMaxLevel = 3
    static let absoluteMaxLevel = 6

    static func clampMaxLevel(_ value: Int) -> Int {
        min(max(value, 0), absoluteMaxLevel)
    }

    // MARK: - Public pipeline

    /// Extract headings from Markdown, build TOC HTML, and inject anchors into body HTML.
    /// - Returns: `(bodyWithAnchors, tocHTML)` — `tocHTML` is empty when disabled or no entries.
    static func apply(
        markdown: String,
        bodyHTML: String,
        maxLevel: Int = defaultMaxLevel
    ) -> (bodyHTML: String, tocHTML: String) {
        let maxLevel = clampMaxLevel(maxLevel)
        guard maxLevel > 0 else {
            return (bodyHTML, "")
        }

        let headings = extractHeadings(from: markdown, maxLevel: maxLevel)
        let withAnchors = injectAnchors(into: bodyHTML, headings: headings)
        let tocEntries = headings.filter { $0.id != nil }
        let toc = tocEntries.isEmpty ? "" : renderNav(entries: tocEntries)
        return (withAnchors, toc)
    }

    // MARK: - Extraction

    /// Parse ATX headings from markdown (skips fenced code). Assigns unique ids for levels ≤ maxLevel.
    /// Fence skipping and ATX parse come from `MarkdownDocument` (#18).
    static func extractHeadings(from markdown: String, maxLevel: Int) -> [Heading] {
        let maxLevel = clampMaxLevel(maxLevel)
        var results: [Heading] = []
        var usedIDs = Set<String>()

        for line in MarkdownDocument.parse(markdown).lines {
            if line.isFenceDelimiter || line.inFence { continue }
            guard let atx = line.heading else { continue }
            let parts = TraceabilityChips.parts(from: atx.text)
            let display = parts.visibleHeadingText
            let id: String? = (maxLevel > 0 && atx.level <= maxLevel)
                ? uniqueSlug(base: TraceabilityChips.preferredAnchorBase(from: atx.text), used: &usedIDs)
                : nil
            results.append(Heading(level: atx.level, text: display, id: id))
        }
        return results
    }

    // MARK: - Anchor injection

    /// Walk HTML headings in document order and attach `id` when the matching extracted heading has one.
    /// Uses Swift `Regex` literals (not `NSRegularExpression`); inline literals stay Sendable under Swift 6.
    static func injectAnchors(into html: String, headings: [Heading]) -> String {
        guard !headings.isEmpty else { return html }

        var output = ""
        var cursor = html.startIndex
        var hi = 0

        // Opening/closing levels compared so mismatched tags are skipped.
        for match in html.matches(of: #/(?i)<h([1-6])(\s[^>]*)?>([\s\S]*?)<\/h([1-6])>/#) {
            let openLevel = String(match.output.1)
            let closeLevel = String(match.output.4)
            guard openLevel == closeLevel else { continue }

            output += html[cursor..<match.range.lowerBound]

            let level = Int(openLevel) ?? 1
            let attrs = match.output.2.map(String.init) ?? ""
            let inner = String(match.output.3)
            let cleanedAttrs = stripExistingID(from: attrs)

            var idAttr = ""
            if hi < headings.count {
                if let id = headings[hi].id {
                    idAttr = #" id="\#(escapeHTMLAttribute(id))""#
                }
                hi += 1
            }

            output += "<h\(level)\(idAttr)\(cleanedAttrs)>\(inner)</h\(level)>"
            cursor = match.range.upperBound
        }

        output += html[cursor...]
        return output
    }

    // MARK: - TOC HTML

    static func renderNav(entries: [Heading], title: String = "Contents") -> String {
        var items = ""
        for entry in entries {
            guard let id = entry.id else { continue }
            let label = escapeHTML(entry.text)
            let href = escapeHTMLAttribute(id)
            items += """
            <li class="toc-level-\(entry.level)"><a href="#\(href)">\(label)</a></li>

            """
        }
        guard !items.isEmpty else { return "" }

        return """
        <nav class="toc" id="toc" aria-label="Table of contents">
          <h2 class="toc-title">\(escapeHTML(title))</h2>
          <ol class="toc-list">
        \(items)  </ol>
        </nav>
        """
    }

    // MARK: - Helpers

    static func slugify(_ text: String) -> String {
        let lowered = text.lowercased()
        var slug = ""
        var lastWasHyphen = false
        for ch in lowered {
            if ch.isLetter || ch.isNumber {
                slug.append(ch)
                lastWasHyphen = false
            } else if ch == "-" || ch == "_" || ch.isWhitespace {
                if !lastWasHyphen && !slug.isEmpty {
                    slug.append("-")
                    lastWasHyphen = true
                }
            }
        }
        while slug.hasSuffix("-") { slug.removeLast() }
        while slug.hasPrefix("-") { slug.removeFirst() }
        if slug.isEmpty { slug = "section" }
        return slug
    }

    private static func uniqueSlug(from text: String, used: inout Set<String>) -> String {
        uniqueSlug(base: slugify(text), used: &used)
    }

    private static func uniqueSlug(base: String, used: inout Set<String>) -> String {
        let normalized = base.isEmpty ? "section" : base
        var candidate = normalized
        var n = 2
        while used.contains(candidate) {
            candidate = "\(normalized)-\(n)"
            n += 1
        }
        used.insert(candidate)
        return candidate
    }

    private static func stripExistingID(from attrs: String) -> String {
        guard !attrs.isEmpty else { return attrs }
        return attrs.replacing(#/(?i)\s*id\s*=\s*("[^"]*"|'[^']*')/#, with: "")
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
