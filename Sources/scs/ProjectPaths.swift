import Foundation

// MARK: - Shared project path / filename literals (internals #23)

/// Canonical relative paths and filenames used across init, build, export, lint, and clean.
/// Keep these here so call sites do not scatter `"output/index.html"` / `"welcome-template.md"`.
enum ProjectPaths {
    /// Legacy single-file scaffold; never a multi-file content source.
    static let welcomeTemplate = "welcome-template.md"

    /// Default HTML artifact from `scs build` (`build.output`).
    static let defaultHTMLOutput = "output/index.html"

    /// Default GFM artifact from `scs export markdown` (`build.markdown_export`).
    static let defaultMarkdownExport = "output/export.md"

    /// Basename used when deriving a GFM path beside an HTML path.
    static let markdownExportBasename = "export.md"

    /// Default stylesheet source path (`build.css`).
    static let defaultStylesheet = "style.css"

    /// Pre-structured-output HTML filename still recognized by `scs clean` / `scs open`.
    static let legacyHTMLOutput = "output.html"
}

// MARK: - Relative path helpers (no CWD absolutizing)

enum RelativePath {
    /// Replace the last path component of a (possibly relative) path without resolving against CWD.
    /// `"dist/docs.html"` + `"export.md"` → `"dist/export.md"`; `"flat.html"` → `"export.md"`.
    static func replacingLastComponent(of path: String, with newLast: String) -> String {
        let ns = path as NSString
        let parent = ns.deletingLastPathComponent
        if parent.isEmpty || parent == "." {
            return newLast
        }
        return (parent as NSString).appendingPathComponent(newLast)
    }
}

// MARK: - Regex literal escaping (Swift Regex / string patterns)

enum RegexLiteral {
    /// Escape characters that are special in regex patterns so `text` matches literally.
    static func escape(_ text: String) -> String {
        var out = ""
        for ch in text {
            switch ch {
            case "\\", ".", "+", "*", "?", "[", "^", "]", "$", "(", ")", "{", "}",
                 "=", "!", "<", ">", "|", ":", "-":
                out.append("\\")
                out.append(ch)
            default:
                out.append(ch)
            }
        }
        return out
    }
}
