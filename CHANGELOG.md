# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html)
as described in [docs/release-process.md](docs/release-process.md).

## [Unreleased]

### Added

- `scs export markdown` — derived GitHub-flavored Markdown monolith for PRs /
  review (`output/export.md` by default); sources stay canonical; owning IDs
  kept in headings; Contents + asset path rewrites (#5 / old #102)
- Assembly layout config (#140): `.specticus/layout.yml` + optional
  `assembly.sections` in config.yml for section order and per-folder sort
  (`lexical`, `reverse_lexical`, `alphanumeric`)
- HTML traceability chips (#149 / #42): owning IDs (`## BR1: Title`) stay in
  source Markdown but render as muted chips under human heading titles; TOC
  omits IDs; anchors prefer lowercase ID slugs (`br1`)
- Style packs (#141): `scs init --style` (`default`, stub `minimal`),
  `doc.style` in config, lint/build warn on unknown ids

### Changed

- Built-in `doc.style` values are a `BuiltInStyleID` type; default HTML / GFM /
  welcome-template / stylesheet paths live on `ProjectPaths`; TOC chips and
  reference rewrites use Swift `Regex` instead of `NSRegularExpression`;
  relative sibling paths stay relative (#23)
- `scs lint` is a list of rules that return `LintFinding` values; the command
  only loads the project, runs the list, prints, and summarizes (#22)
- ID prefix inference is a `PrefixCatalog` data table (title / filename tokens +
  specificity) instead of two hand-ordered `contains` ladders; `TC` still covers
  both test case and technical constraint (#19)
- `scs build` and `scs export markdown` share `DocumentPipeline` for assemble →
  optional heading numbers → asset publish; `DocumentGenerator.writeOutput` no
  longer prints (commands print `Wrote …`) (#21)
- `IdsManager` is a thin facade: scanning, `ids.json` / audit persistence,
  assignment, and user-facing text live in `IdsScanner`, `IdsStore`,
  `IdsAssigner`, and `IdsReporter` (#20)
- One Markdown document pass: `MarkdownDocument` walks fences, blockquotes,
  HTML comments, tables, and ATX headings once; `HeadingNumberer`,
  `TableOfContents`, and `IdsManager` consume that model (#18)
- Library failures (`DocumentGenerator`, `SpecticusProject`, style packs) throw
  `SpecticusError`. Commands translate that to the same validation text as
  before (#17)
- `.specticus/layout.yml` is the pack’s complete section map when present
  (non-default packs are not padded with Path A verticals) (#141)

### Fixed

- `ids assign` no longer mints owning IDs on structural section / vertical
  titles (e.g. `# Business Requirements`, `# Technical Specifications`) (#151);
  child requirement headings still get IDs as before
- Release binaries workflow: register and run packaging for macOS arm64 and
  Linux x86_64; Linux still ships the fuller `--static-swift-stdlib` binary
  and is smoke-tested on a runner without a Swift container (#120)

## [0.2.1] - 2026-08-19

Vertical default template layout, grayscale HTML theme, and README release badges.

### Added

- README badges for CI, Release binaries workflow, per-platform release matrix
  (macOS arm64 / Linux x86_64 / Linux arm64), Windows planned, and latest release (#137)

### Changed

- Default HTML theme: grayscale (no accent color), Helvetica/Arial stack, left
  sidebar TOC in the browser and linear print layout without the menu (#143)
- Default `scs init` skeleton uses **vertical section folders** (requirements,
  specs, glossaries, notes, …) with nested feature folders supported; ADR/BDR
  gain `rejected/`; appendices include TS→BR mapping; flat `00N-*.md` projects
  remain supported (#139)

## [0.2.0] - 2026-08-13

Public command rename and terminal brand chrome. Pre-1.0: scripts that call
`specticus` as a binary name should switch to **`scs`**.

### Changed

- **CLI command renamed** from `specticus` to **`scs`** (#133). Install via
  Homebrew remains `brew install specticus` (formula/tap name); the binary on
  `PATH` is `scs`.

### Added

- ASCII **specticus** wordmark at the top of `scs --help` and `scs --version`
  when stdout is a TTY (#135)

## [0.1.0] - 2026-08-06

First tagged public release of specticus (Path A foundation): Markdown specs as
code, stable traceability IDs, HTML output, and install paths for macOS and Linux.

### Added

- CLI: `init`, `build`, `open`, `lint`, `clean`, and `ids` (assign, status,
  accept-drift, prune-orphans) for Git-native specifications
- Stable human-readable traceability IDs (`BR1`, `TS2`, …) with drift detection,
  lifecycle tooling, and workflow docs (`docs/traceability-ids.md`)
- Hierarchical heading numbering, TOC, structured HTML assets, build stamps
- Homebrew formula and tap install path for macOS (`Formula/specticus.rb`,
  `docs/homebrew.md`) (#119)
- Prebuilt GitHub Release binaries for **macOS arm64** and **Linux** (x86_64,
  arm64), with packaging script and release workflow (#120)
- `scs open` to launch built HTML in the default browser (#122)
- Release process, versioning, and changelog policy (`docs/release-process.md`)
  (#52)
- Maintainer-driven contribution guide (`CONTRIBUTING.md`)
- Security policy and private vulnerability reporting (`SECURITY.md`)
- Code of conduct (`CODE_OF_CONDUCT.md`)
- Apache 2.0 license

### Fixed

- Homebrew and manual installs ship the SPM resource bundle with the binary so
  `scs init` can load embedded Skeleton templates (`Bundle.module`)
- Linux prebuilt archives link the Swift standard library statically so the
  binary runs without `libswiftCore.so` / a local Swift toolchain

### Changed

- README installation prefers Homebrew on macOS; prebuilt binaries and source
  build are documented alternatives
- README contributing section aligned with maintainer-driven posture

<!--
When cutting a release:
1. Rename [Unreleased] notes into ## [X.Y.Z] - YYYY-MM-DD
2. Set Sources/scs version (Brand.version) to "X.Y.Z"
3. Tag vX.Y.Z and create a GitHub Release
4. Keep an empty ## [Unreleased] section above
See docs/release-process.md.
-->
