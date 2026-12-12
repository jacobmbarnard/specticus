import Foundation

// MARK: - Style packs / multi-template registry (#141 / internals #23)

/// Built-in `doc.style` / `scs init --style` values.
///
/// Config and CLI still accept arbitrary strings so unknown YAML warns instead of crashing;
/// compare with this type (or `StylePackRegistry.pack`) instead of raw `"default"` / `"minimal"`.
enum BuiltInStyleID: String, CaseIterable, Sendable {
    case `default` = "default"
    case minimal = "minimal"

    /// Path A / SRS-ish vertical template (current init skeleton).
    static let pathA = BuiltInStyleID.default

    var summary: String {
        switch self {
        case .default:
            return "Path A vertical specs (business/tech requirements, glossaries, ADRs/BDRs, …)"
        case .minimal:
            return "Sparse vertical stub (metadata, overview, requirements, diagrams, ADRs)"
        }
    }

    /// Folder name of the skeleton tree inside `resourceParent`.
    var resourceDirectory: String {
        switch self {
        case .default: return "Skeleton"
        case .minimal: return "minimal"
        }
    }

    /// Bundle subdirectory that contains `resourceDirectory` (SPM `Resources/…`).
    var resourceParent: String {
        switch self {
        case .default: return "Resources"
        case .minimal: return "Resources/Styles"
        }
    }

    var stylePack: StylePack {
        StylePack(
            id: rawValue,
            summary: summary,
            resourceDirectory: resourceDirectory,
            resourceParent: resourceParent
        )
    }

    /// Parse a normalized style string; `nil` when not a built-in.
    static func parse(_ id: String) -> BuiltInStyleID? {
        BuiltInStyleID(rawValue: StylePackRegistry.normalizeID(id))
    }
}

/// A built-in (or later external) documentation style pack.
///
/// On disk under `Resources/`:
/// - `default` stays at `Resources/Skeleton/` (Path A; not moved to `Styles/default`)
/// - additional packs live at `Resources/Styles/<id>/`
struct StylePack: Equatable, Sendable {
    /// Stable id used by `scs init --style` and `doc.style` in config.
    var id: String
    /// Short help text for `scs init --help`.
    var summary: String
    /// Folder name of the skeleton tree inside `resourceParent`.
    var resourceDirectory: String
    /// Bundle subdirectory that contains `resourceDirectory` (SPM `Resources/…`).
    var resourceParent: String

    init(
        id: String,
        summary: String,
        resourceDirectory: String,
        resourceParent: String = "Resources"
    ) {
        self.id = id
        self.summary = summary
        self.resourceDirectory = resourceDirectory
        self.resourceParent = resourceParent
    }
}

enum StylePackRegistry {
    /// Path A / SRS-ish vertical template (current init skeleton).
    static let defaultPackID = BuiltInStyleID.default.rawValue

    /// Sparse stub pack — proves a second built-in style without shipping a full paradigm.
    static let minimalPackID = BuiltInStyleID.minimal.rawValue

    /// Built-in packs. Adding a style later ≈ new `BuiltInStyleID` case + resources.
    static let builtIn: [StylePack] = BuiltInStyleID.allCases.map(\.stylePack)

    static var builtInIDs: [String] { BuiltInStyleID.allCases.map(\.rawValue) }

    static func normalizeID(_ id: String) -> String {
        id.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    static func pack(id: String) -> StylePack? {
        BuiltInStyleID.parse(id)?.stylePack
    }

    /// Non-nil when `id` is not a built-in pack (empty/missing already defaulted in config).
    static func unknownStyleDiagnostic(_ id: String) -> String? {
        let key = normalizeID(id)
        guard !key.isEmpty, BuiltInStyleID.parse(key) == nil else { return nil }
        let known = builtInIDs.joined(separator: ", ")
        return "Unknown documentation style '\(id)'. Built-in styles: \(known). Missing `doc.style` still means `\(defaultPackID)`."
    }

    /// Resolve embedded skeleton URL for a pack id.
    static func skeletonURL(forPackID id: String = defaultPackID) throws -> URL {
        guard let pack = pack(id: id) else {
            let known = builtInIDs.joined(separator: ", ")
            throw SpecticusError.unknownStylePack(id: id, known: known)
        }
        guard let url = Bundle.module.url(
            forResource: pack.resourceDirectory,
            withExtension: nil,
            subdirectory: pack.resourceParent
        ) else {
            throw SpecticusError.missingBundledResources(
                packID: pack.id,
                resourceParent: pack.resourceParent,
                resourceDirectory: pack.resourceDirectory
            )
        }
        return url
    }

    static var helpListing: String {
        builtIn.map { "  \($0.id) — \($0.summary)" }.joined(separator: "\n")
    }
}
