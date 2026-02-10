# Versioning-SubAgent

A semantic versioning and changelog management system that maintains clear, engaging version history for software projects.

## Overview

This project provides the infrastructure and tooling for consistent semantic versioning and structured changelog maintenance. It follows [Semantic Versioning 2.0.0](https://semver.org/) and the [Keep a Changelog](https://keepachangelog.com/) format.

## Project Structure

```
.
├── VERSION                        # Single source of truth for current version
├── CHANGELOG.md                   # Human-readable changelog with full history
├── version.json                   # Machine-readable version manifest with metadata
├── scripts/
│   ├── bump-version.sh            # Automated version bump utility
│   ├── validate-version.sh        # Cross-file version consistency checker
│   └── generate-changelog-entry.sh  # Changelog template generator from commits
└── README.md                      # This file
```

## Version Files

| File | Purpose | Format |
|------|---------|--------|
| `VERSION` | Current version number | Plain text (e.g., `0.1.0`) |
| `version.json` | Structured version metadata | JSON with version components, dates, and history |
| `CHANGELOG.md` | Human-readable release notes | Markdown with structured sections |

## Semantic Versioning Rules

Versions follow the `MAJOR.MINOR.PATCH` format:

- **MAJOR** — Breaking changes, architecture overhauls, incompatible API changes
- **MINOR** — New features, significant enhancements, backwards-compatible additions
- **PATCH** — Bug fixes, documentation updates, minor tweaks

## Bumping Versions

Use the bump script to increment the version:

```bash
# Bump patch version (0.2.0 -> 0.2.1)
./scripts/bump-version.sh patch

# Bump minor version (0.2.0 -> 0.3.0)
./scripts/bump-version.sh minor

# Bump major version (0.2.0 -> 1.0.0)
./scripts/bump-version.sh major

# Preview a bump without making changes
./scripts/bump-version.sh minor --dry-run

# Bump with custom title and summary for the history entry
./scripts/bump-version.sh minor --title "New Features" --summary "Added new tooling capabilities"
```

The script updates `VERSION`, `version.json` (including version history), automatically.

## Validating Versions

Ensure all version files are consistent before releasing:

```bash
# Basic validation (checks file existence, format, and cross-file consistency)
./scripts/validate-version.sh

# Strict validation (also checks version.json metadata and history)
./scripts/validate-version.sh --strict
```

## Generating Changelog Entries

Auto-generate a changelog template from git commit history:

```bash
# Generate from all commits since last tag (or all commits if no tags)
./scripts/generate-changelog-entry.sh

# Generate from a specific starting point
./scripts/generate-changelog-entry.sh --since v0.1.0

# Generate with a custom title
./scripts/generate-changelog-entry.sh --title "Performance Improvements"

# Combine options
./scripts/generate-changelog-entry.sh --since v0.1.0 --title "Bug Fixes"
```

The generator categorizes commits by conventional commit prefix and suggests the appropriate version bump type.

## Conventional Commits

This project uses [Conventional Commits](https://www.conventionalcommits.org/) to categorize changes:

| Prefix | Description | Version Impact |
|--------|-------------|----------------|
| `feat:` | New feature | Minor bump |
| `fix:` | Bug fix | Patch bump |
| `docs:` | Documentation only | Patch bump |
| `refactor:` | Code restructuring | Patch bump |
| `test:` | Adding/updating tests | Patch bump |
| `chore:` | Maintenance tasks | Patch bump |
| `perf:` | Performance improvement | Patch bump |
| `BREAKING CHANGE:` | Incompatible changes | Major bump |

## Changelog Format

Each changelog entry includes:

1. **Version Header** — Version number and descriptive title
2. **Metadata** — Release date and type classification
3. **Summary** — Overview paragraph with context
4. **Features/Fixes** — Organized sections with emoji indicators
5. **User Benefits** — Why the changes matter
6. **Technical Details** — Implementation specifics
7. **Future Plans** — Potential upcoming enhancements

## Workflow

1. Make changes following conventional commit format
2. Run `./scripts/bump-version.sh <type>` to bump the version
3. Run `./scripts/generate-changelog-entry.sh` to generate a changelog template
4. Edit and add the entry to `CHANGELOG.md`
5. Run `./scripts/validate-version.sh --strict` to verify consistency
6. Commit the version bump: `git commit -am "release: vX.Y.Z"`
7. Tag the release: `git tag vX.Y.Z`
8. Push with tags: `git push origin main --tags`

## Current Version

**0.2.0** — See [CHANGELOG.md](CHANGELOG.md) for details.
