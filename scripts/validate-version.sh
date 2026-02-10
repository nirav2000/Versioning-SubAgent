#!/usr/bin/env bash
#
# validate-version.sh — Version consistency validator
#
# Ensures version numbers are consistent across all version files
# and conform to Semantic Versioning 2.0.0 format.
#
# Usage:
#   ./scripts/validate-version.sh [--strict]
#
# Options:
#   --strict    Also validate version.json metadata fields
#
# Exit codes:
#   0  All checks passed
#   1  Validation errors found

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
VERSION_FILE="$PROJECT_ROOT/VERSION"
VERSION_JSON="$PROJECT_ROOT/version.json"
CHANGELOG="$PROJECT_ROOT/CHANGELOG.md"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

STRICT=false
ERRORS=0
WARNINGS=0

if [[ "${1:-}" == "--strict" ]]; then
    STRICT=true
fi

pass() {
    echo -e "  ${GREEN}✓${NC} $1"
}

fail() {
    echo -e "  ${RED}✗${NC} $1"
    ERRORS=$((ERRORS + 1))
}

warn() {
    echo -e "  ${YELLOW}⚠${NC} $1"
    WARNINGS=$((WARNINGS + 1))
}

echo -e "${BLUE}Version Validation${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# --- Check 1: VERSION file exists and has valid format ---
echo -e "${BLUE}Checking VERSION file...${NC}"

if [[ ! -f "$VERSION_FILE" ]]; then
    fail "VERSION file not found at $VERSION_FILE"
else
    VERSION_CONTENT=$(tr -d '[:space:]' < "$VERSION_FILE")

    if [[ "$VERSION_CONTENT" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        pass "VERSION file format is valid: $VERSION_CONTENT"
    elif [[ "$VERSION_CONTENT" =~ ^[0-9]+\.[0-9]+\.[0-9]+-[a-zA-Z0-9.]+$ ]]; then
        pass "VERSION file format is valid (with prerelease): $VERSION_CONTENT"
    else
        fail "VERSION file has invalid format: '$VERSION_CONTENT' (expected X.Y.Z)"
    fi
fi

echo ""

# --- Check 2: version.json exists and is valid JSON ---
echo -e "${BLUE}Checking version.json...${NC}"

if [[ ! -f "$VERSION_JSON" ]]; then
    fail "version.json not found at $VERSION_JSON"
else
    # Check if it's valid JSON (using python as a portable JSON validator)
    if python3 -c "import json; json.load(open('$VERSION_JSON'))" 2>/dev/null; then
        pass "version.json is valid JSON"
    else
        fail "version.json is not valid JSON"
    fi

    # Extract version from version.json
    JSON_VERSION=$(python3 -c "import json; print(json.load(open('$VERSION_JSON'))['version'])" 2>/dev/null || echo "")

    if [[ -n "$JSON_VERSION" ]]; then
        pass "version.json contains version field: $JSON_VERSION"
    else
        fail "version.json missing 'version' field"
    fi

    # Check version components match
    if [[ "$STRICT" == true && -n "$JSON_VERSION" ]]; then
        JSON_MAJOR=$(python3 -c "import json; print(json.load(open('$VERSION_JSON'))['major'])" 2>/dev/null || echo "")
        JSON_MINOR=$(python3 -c "import json; print(json.load(open('$VERSION_JSON'))['minor'])" 2>/dev/null || echo "")
        JSON_PATCH=$(python3 -c "import json; print(json.load(open('$VERSION_JSON'))['patch'])" 2>/dev/null || echo "")

        IFS='.' read -r EXPECTED_MAJOR EXPECTED_MINOR EXPECTED_PATCH <<< "$JSON_VERSION"

        if [[ "$JSON_MAJOR" == "$EXPECTED_MAJOR" && "$JSON_MINOR" == "$EXPECTED_MINOR" && "$JSON_PATCH" == "$EXPECTED_PATCH" ]]; then
            pass "version.json components match version string"
        else
            fail "version.json components ($JSON_MAJOR.$JSON_MINOR.$JSON_PATCH) don't match version string ($JSON_VERSION)"
        fi

        # Check released date format
        RELEASED=$(python3 -c "import json; print(json.load(open('$VERSION_JSON'))['released'])" 2>/dev/null || echo "")
        if [[ "$RELEASED" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]; then
            pass "Release date format is valid: $RELEASED"
        else
            fail "Release date format is invalid: '$RELEASED' (expected YYYY-MM-DD)"
        fi

        # Check history array exists
        HISTORY_COUNT=$(python3 -c "import json; print(len(json.load(open('$VERSION_JSON'))['history']))" 2>/dev/null || echo "0")
        if [[ "$HISTORY_COUNT" -gt 0 ]]; then
            pass "Version history contains $HISTORY_COUNT entries"
        else
            warn "Version history is empty"
        fi
    fi
fi

echo ""

# --- Check 3: Cross-file consistency ---
echo -e "${BLUE}Checking cross-file consistency...${NC}"

if [[ -f "$VERSION_FILE" && -f "$VERSION_JSON" ]]; then
    VERSION_FROM_FILE=$(tr -d '[:space:]' < "$VERSION_FILE")
    VERSION_FROM_JSON=$(python3 -c "import json; print(json.load(open('$VERSION_JSON'))['version'])" 2>/dev/null || echo "")

    if [[ "$VERSION_FROM_FILE" == "$VERSION_FROM_JSON" ]]; then
        pass "VERSION and version.json are in sync: $VERSION_FROM_FILE"
    else
        fail "Version mismatch: VERSION=$VERSION_FROM_FILE, version.json=$VERSION_FROM_JSON"
    fi
fi

echo ""

# --- Check 4: Changelog contains current version ---
echo -e "${BLUE}Checking CHANGELOG.md...${NC}"

if [[ ! -f "$CHANGELOG" ]]; then
    warn "CHANGELOG.md not found"
else
    CURRENT_VER=$(tr -d '[:space:]' < "$VERSION_FILE" 2>/dev/null || echo "")

    if [[ -n "$CURRENT_VER" ]] && grep -q "## .*$CURRENT_VER" "$CHANGELOG"; then
        pass "CHANGELOG.md contains entry for current version $CURRENT_VER"
    else
        fail "CHANGELOG.md missing entry for current version $CURRENT_VER"
    fi

    # Count changelog entries
    ENTRY_COUNT=$(grep -c "^## " "$CHANGELOG" 2>/dev/null || echo "0")
    pass "CHANGELOG.md contains $ENTRY_COUNT version entries"
fi

echo ""

# --- Summary ---
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
if [[ $ERRORS -eq 0 ]]; then
    echo -e "${GREEN}All checks passed!${NC} ($WARNINGS warnings)"
    exit 0
else
    echo -e "${RED}$ERRORS error(s) found${NC}, $WARNINGS warning(s)"
    exit 1
fi
