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
#   ./scripts/bump-version.sh minor --title "New Features" --summary "Added new tooling"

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
BUMP_TITLE=""
BUMP_SUMMARY=""

shift
while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run)
            DRY_RUN=true
            shift
            ;;
        --title)
            BUMP_TITLE="$2"
            shift 2
            ;;
        --summary)
            BUMP_SUMMARY="$2"
            shift 2
            ;;
        *)
            echo -e "${RED}Unknown option: $1${NC}"
            usage
            ;;
    esac
done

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

# Update version.json using python3 for safe, targeted JSON manipulation
if [[ -f "$VERSION_JSON" ]]; then
    TITLE="${BUMP_TITLE:-}"
    if [[ -z "$TITLE" ]]; then
        case "$BUMP_TYPE" in
            major) TITLE="Major Release" ;;
            minor) TITLE="Feature Release" ;;
            patch) TITLE="Patch Release" ;;
        esac
    fi

    SUMMARY="${BUMP_SUMMARY:-Version $NEW_VERSION released on $TODAY.}"

    python3 -c "
import json, sys
with open('$VERSION_JSON', 'r') as f:
    data = json.load(f)

# Update top-level version fields only (not history entries)
data['version'] = '$NEW_VERSION'
data['major'] = $NEW_MAJOR
data['minor'] = $NEW_MINOR
data['patch'] = $NEW_PATCH
data['released'] = '$TODAY'

# Append history entry
data['history'].append({
    'version': '$NEW_VERSION',
    'date': '$TODAY',
    'type': '$BUMP_TYPE',
    'title': '$TITLE',
    'summary': '$SUMMARY'
})

with open('$VERSION_JSON', 'w') as f:
    json.dump(data, f, indent=2)
    f.write('\n')
" 2>/dev/null

    if [[ $? -eq 0 ]]; then
        echo -e "${GREEN}✓${NC} Updated version.json (version, metadata, and history)"
    else
        echo -e "${YELLOW}⚠${NC} Could not update version.json (python3 required)"
    fi
fi

echo ""
echo -e "${GREEN}Version bumped to $NEW_VERSION successfully!${NC}"
echo ""
echo "Next steps:"
echo "  1. Update CHANGELOG.md with details for version $NEW_VERSION"
echo "     Tip: Run ./scripts/generate-changelog-entry.sh to auto-generate a template"
echo "  2. Run ./scripts/validate-version.sh --strict to verify consistency"
echo "  3. Commit: git commit -am \"release: v$NEW_VERSION\""
echo "  4. Tag:    git tag v$NEW_VERSION"
echo "  5. Push:   git push origin main --tags"
