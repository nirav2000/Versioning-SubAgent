#!/usr/bin/env bash
#
# bump-version.sh — Semantic version bump utility
#
# Usage:
#   ./scripts/bump-version.sh <major|minor|patch> [--dry-run]
#
# Examples:
#   ./scripts/bump-version.sh patch          # 0.1.0 -> 0.1.1
#   ./scripts/bump-version.sh minor          # 0.1.0 -> 0.2.0
#   ./scripts/bump-version.sh major          # 0.1.0 -> 1.0.0
#   ./scripts/bump-version.sh minor --dry-run  # Preview without writing

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
VERSION_FILE="$PROJECT_ROOT/VERSION"
VERSION_JSON="$PROJECT_ROOT/version.json"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

usage() {
    echo "Usage: $0 <major|minor|patch> [--dry-run]"
    echo ""
    echo "Bump the project version following semantic versioning rules."
    echo ""
    echo "Arguments:"
    echo "  major      Breaking changes, architecture overhauls"
    echo "  minor      New features, significant enhancements"
    echo "  patch      Bug fixes, documentation, minor tweaks"
    echo ""
    echo "Options:"
    echo "  --dry-run  Preview the version bump without writing files"
    exit 1
}

# Validate arguments
if [[ $# -lt 1 ]]; then
    usage
fi

BUMP_TYPE="$1"
DRY_RUN=false

if [[ "${2:-}" == "--dry-run" ]]; then
    DRY_RUN=true
fi

if [[ "$BUMP_TYPE" != "major" && "$BUMP_TYPE" != "minor" && "$BUMP_TYPE" != "patch" ]]; then
    echo -e "${RED}Error: Invalid bump type '$BUMP_TYPE'. Must be major, minor, or patch.${NC}"
    usage
fi

# Read current version
if [[ ! -f "$VERSION_FILE" ]]; then
    echo -e "${RED}Error: VERSION file not found at $VERSION_FILE${NC}"
    exit 1
fi

CURRENT_VERSION=$(tr -d '[:space:]' < "$VERSION_FILE")

# Parse version components
IFS='.' read -r MAJOR MINOR PATCH <<< "$CURRENT_VERSION"

# Validate parsed components
if [[ -z "$MAJOR" || -z "$MINOR" || -z "$PATCH" ]]; then
    echo -e "${RED}Error: Could not parse version '$CURRENT_VERSION'. Expected format: X.Y.Z${NC}"
    exit 1
fi

# Calculate new version
case "$BUMP_TYPE" in
    major)
        NEW_MAJOR=$((MAJOR + 1))
        NEW_MINOR=0
        NEW_PATCH=0
        ;;
    minor)
        NEW_MAJOR=$MAJOR
        NEW_MINOR=$((MINOR + 1))
        NEW_PATCH=0
        ;;
    patch)
        NEW_MAJOR=$MAJOR
        NEW_MINOR=$MINOR
        NEW_PATCH=$((PATCH + 1))
        ;;
esac

NEW_VERSION="${NEW_MAJOR}.${NEW_MINOR}.${NEW_PATCH}"
TODAY=$(date +%Y-%m-%d)

echo -e "${BLUE}Version Bump Summary${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo -e "  Type:     ${YELLOW}$BUMP_TYPE${NC}"
echo -e "  Current:  ${RED}$CURRENT_VERSION${NC}"
echo -e "  New:      ${GREEN}$NEW_VERSION${NC}"
echo -e "  Date:     $TODAY"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [[ "$DRY_RUN" == true ]]; then
    echo ""
    echo -e "${YELLOW}Dry run — no files were modified.${NC}"
    exit 0
fi

# Update VERSION file
echo "$NEW_VERSION" > "$VERSION_FILE"
echo -e "${GREEN}✓${NC} Updated VERSION file"

# Update version.json
if [[ -f "$VERSION_JSON" ]]; then
    # Use a temporary file for safe in-place editing
    TMP_FILE=$(mktemp)

    # Update version fields in version.json
    sed -e "s/\"version\": \"$CURRENT_VERSION\"/\"version\": \"$NEW_VERSION\"/" \
        -e "s/\"major\": $MAJOR/\"major\": $NEW_MAJOR/" \
        -e "s/\"minor\": $MINOR/\"minor\": $NEW_MINOR/" \
        -e "s/\"patch\": $PATCH/\"patch\": $NEW_PATCH/" \
        -e "s/\"released\": \"[0-9-]*\"/\"released\": \"$TODAY\"/" \
        "$VERSION_JSON" > "$TMP_FILE"

    mv "$TMP_FILE" "$VERSION_JSON"
    echo -e "${GREEN}✓${NC} Updated version.json"
fi

echo ""
echo -e "${GREEN}Version bumped to $NEW_VERSION successfully!${NC}"
echo ""
echo "Next steps:"
echo "  1. Update CHANGELOG.md with details for version $NEW_VERSION"
echo "  2. Commit: git commit -am \"release: v$NEW_VERSION\""
echo "  3. Tag:    git tag v$NEW_VERSION"
echo "  4. Push:   git push origin main --tags"
