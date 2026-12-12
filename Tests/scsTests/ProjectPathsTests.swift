import Testing
import Foundation
@testable import scs

// MARK: - Style ids, relative paths, Regex helpers (internals #23)

@Test func builtInStyleIDParsesDefaultAndMinimal() {
    #expect(BuiltInStyleID.parse("default") == .default)
    #expect(BuiltInStyleID.parse("DEFAULT") == .default)
    #expect(BuiltInStyleID.parse("  minimal ") == .minimal)
    #expect(BuiltInStyleID.parse("unknown") == nil)
    #expect(BuiltInStyleID.parse("") == nil)
}

@Test func builtInStyleIDDrivesRegistryPacks() {
    #expect(StylePackRegistry.pack(id: BuiltInStyleID.default.rawValue)?.id == "default")
    #expect(StylePackRegistry.pack(id: BuiltInStyleID.minimal.rawValue)?.resourceDirectory == "minimal")
    #expect(StylePackRegistry.builtInIDs == BuiltInStyleID.allCases.map(\.rawValue))
    #expect(StylePackRegistry.unknownStyleDiagnostic("custom-pack") != nil)
    #expect(StylePackRegistry.unknownStyleDiagnostic(BuiltInStyleID.default.rawValue) == nil)
}

@Test func projectPathsCentralizeDefaultArtifacts() {
    #expect(ProjectPaths.defaultHTMLOutput == "output/index.html")
    #expect(ProjectPaths.defaultMarkdownExport == "output/export.md")
    #expect(ProjectPaths.welcomeTemplate == "welcome-template.md")
    #expect(SpecticusConfig.default.build.output == ProjectPaths.defaultHTMLOutput)
    #expect(SpecticusConfig.default.build.markdownExport == ProjectPaths.defaultMarkdownExport)
    #expect(SpecticusConfig.default.build.css == ProjectPaths.defaultStylesheet)
    #expect(MarkdownExporter.defaultOutputPath == ProjectPaths.defaultMarkdownExport)
}

@Test func relativePathReplacingLastComponentKeepsRelativeParents() {
    #expect(
        RelativePath.replacingLastComponent(of: "dist/docs.html", with: "export.md")
            == "dist/export.md"
    )
    #expect(
        RelativePath.replacingLastComponent(of: "output/index.html", with: ProjectPaths.markdownExportBasename)
            == "output/export.md"
    )
    #expect(
        RelativePath.replacingLastComponent(of: "flat.html", with: "export.md")
            == "export.md"
    )
    // Must not absolutize against CWD (the old URL(fileURLWithPath:) trap).
    let beside = MarkdownExporter.defaultPathBesideHTML("dist/docs.html")
    #expect(beside == "dist/export.md")
    #expect(!beside.hasPrefix("/"))
}

@Test func regexLiteralEscapeKeepsMetacharactersLiteral() {
    let path = "images/foo.bar(1).png"
    let escaped = RegexLiteral.escape(path)
    #expect(escaped.contains(#"\."#))
    #expect(escaped.contains(#"\("#))
    #expect(escaped.contains(#"\)"#))
    let regex = try! Regex(escaped)
    #expect("prefix \(path) suffix".contains(regex))
}
