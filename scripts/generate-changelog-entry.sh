#!/usr/bin/env bash
#
# generate-changelog-entry.sh — Changelog entry generator from git commits
#
# Analyzes git commits since the last version tag and generates a structured
# changelog entry template following the project's changelog format.
#
# Usage:
#   ./scripts/generate-changelog-entry.sh [--since <tag|commit>] [--title <title>]
#
# Options:
#   --since <ref>    Git ref to start from (default: last version tag or first commit)
#   --title <title>  Title for the changelog entry (default: auto-generated)
#
# Output:
#   Prints a formatted changelog entry to stdout, ready to paste into CHANGELOG.md

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
VERSION_FILE="$PROJECT_ROOT/VERSION"

# Colors for stderr output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

SINCE=""
TITLE=""

# Parse arguments
while [[ $# -gt 0 ]]; do
    case "$1" in
        --since)
            SINCE="$2"
            shift 2
            ;;
        --title)
            TITLE="$2"
            shift 2
            ;;
        *)
            echo -e "${RED}Unknown option: $1${NC}" >&2
            echo "Usage: $0 [--since <tag|commit>] [--title <title>]" >&2
            exit 1
            ;;
    esac
done

# Get current version
CURRENT_VERSION=$(tr -d '[:space:]' < "$VERSION_FILE")
TODAY=$(date +%Y-%m-%d)

# Determine the starting point for commit analysis
if [[ -z "$SINCE" ]]; then
    # Try to find the last version tag
    LAST_TAG=$(git -C "$PROJECT_ROOT" describe --tags --abbrev=0 2>/dev/null || echo "")
    if [[ -n "$LAST_TAG" ]]; then
        SINCE="$LAST_TAG"
        echo -e "${BLUE}Analyzing commits since tag: $LAST_TAG${NC}" >&2
    else
        # No tags, use all commits
        SINCE=$(git -C "$PROJECT_ROOT" rev-list --max-parents=0 HEAD 2>/dev/null || echo "HEAD~10")
        echo -e "${BLUE}No version tags found. Analyzing all commits.${NC}" >&2
    fi
fi

# Collect commits by category
declare -A CATEGORIES
CATEGORIES=(
    [feat]=""
    [fix]=""
    [docs]=""
    [refactor]=""
    [test]=""
    [chore]=""
    [perf]=""
    [other]=""
)

BREAKING_CHANGES=""

while IFS= read -r line; do
    [[ -z "$line" ]] && continue

    # Check for breaking changes
    if echo "$line" | grep -qi "BREAKING CHANGE\|breaking:"; then
        BREAKING_CHANGES="${BREAKING_CHANGES}\n- $line"
        continue
    fi

    # Categorize by conventional commit prefix
    CATEGORIZED=false
    for prefix in feat fix docs refactor test chore perf; do
        if echo "$line" | grep -qi "^${prefix}[:(]"; then
            # Strip the prefix for cleaner output
            CLEAN=$(echo "$line" | sed -E "s/^${prefix}(\([^)]*\))?:\s*//" | sed 's/^\s*//')
            SCOPE=$(echo "$line" | grep -oP "^${prefix}\(\K[^)]*" || echo "")
            if [[ -n "$SCOPE" ]]; then
                CATEGORIES[$prefix]="${CATEGORIES[$prefix]}\n- **$SCOPE:** $CLEAN"
            else
                CATEGORIES[$prefix]="${CATEGORIES[$prefix]}\n- $CLEAN"
            fi
            CATEGORIZED=true
            break
        fi
    done

    if [[ "$CATEGORIZED" == false ]]; then
        CATEGORIES[other]="${CATEGORIES[other]}\n- $line"
    fi

done < <(git -C "$PROJECT_ROOT" log "$SINCE..HEAD" --pretty=format:"%s" 2>/dev/null || echo "")

# Determine release type based on changes
RELEASE_TYPE="patch"
if [[ -n "$BREAKING_CHANGES" ]]; then
    RELEASE_TYPE="major"
elif [[ -n "${CATEGORIES[feat]}" ]]; then
    RELEASE_TYPE="minor"
fi

# Map release type to emoji
case "$RELEASE_TYPE" in
    major) TYPE_EMOJI="💥 Breaking Release" ;;
    minor) TYPE_EMOJI="🚀 Feature Release" ;;
    patch) TYPE_EMOJI="🔧 Patch Release" ;;
esac

# Auto-generate title if not provided
if [[ -z "$TITLE" ]]; then
    if [[ -n "${CATEGORIES[feat]}" ]]; then
        TITLE="New Features"
    elif [[ -n "${CATEGORIES[fix]}" ]]; then
        TITLE="Bug Fixes"
    elif [[ -n "${CATEGORIES[docs]}" ]]; then
        TITLE="Documentation Update"
    elif [[ -n "${CATEGORIES[refactor]}" ]]; then
        TITLE="Refactoring"
    else
        TITLE="Maintenance"
    fi
fi

# Count total changes
TOTAL_CHANGES=0
for prefix in feat fix docs refactor test chore perf other; do
    if [[ -n "${CATEGORIES[$prefix]}" ]]; then
        COUNT=$(echo -e "${CATEGORIES[$prefix]}" | grep -c "^-" || echo "0")
        TOTAL_CHANGES=$((TOTAL_CHANGES + COUNT))
    fi
done

echo -e "${GREEN}Generated changelog entry for v$CURRENT_VERSION ($TOTAL_CHANGES changes)${NC}" >&2
echo -e "${YELLOW}Suggested bump type: $RELEASE_TYPE${NC}" >&2
echo "" >&2

# --- Output the changelog entry ---

echo "## 🎉 Version $CURRENT_VERSION - $TITLE"
echo ""
echo "**Release Date:** $TODAY"
echo "**Type:** $TYPE_EMOJI"
echo ""
echo "### 📝 Summary"
echo ""
echo "<!-- Write a 1-2 paragraph summary of this release -->"
echo ""

# Breaking changes section
if [[ -n "$BREAKING_CHANGES" ]]; then
    echo "### 💥 Breaking Changes"
    echo ""
    echo -e "$BREAKING_CHANGES"
    echo ""
fi

# Features
if [[ -n "${CATEGORIES[feat]}" ]]; then
    echo "### ✨ Features"
    echo ""
    echo -e "${CATEGORIES[feat]}"
    echo ""
fi

# Bug fixes
if [[ -n "${CATEGORIES[fix]}" ]]; then
    echo "### 🐛 Bug Fixes"
    echo ""
    echo -e "${CATEGORIES[fix]}"
    echo ""
fi

# Performance
if [[ -n "${CATEGORIES[perf]}" ]]; then
    echo "### ⚡ Performance"
    echo ""
    echo -e "${CATEGORIES[perf]}"
    echo ""
fi

# Documentation
if [[ -n "${CATEGORIES[docs]}" ]]; then
    echo "### 📖 Documentation"
    echo ""
    echo -e "${CATEGORIES[docs]}"
    echo ""
fi

# Refactoring
if [[ -n "${CATEGORIES[refactor]}" ]]; then
    echo "### ♻️ Refactoring"
    echo ""
    echo -e "${CATEGORIES[refactor]}"
    echo ""
fi

# Tests
if [[ -n "${CATEGORIES[test]}" ]]; then
    echo "### 🧪 Tests"
    echo ""
    echo -e "${CATEGORIES[test]}"
    echo ""
fi

# Chores
if [[ -n "${CATEGORIES[chore]}" ]]; then
    echo "### 🔨 Maintenance"
    echo ""
    echo -e "${CATEGORIES[chore]}"
    echo ""
fi

# Other uncategorized
if [[ -n "${CATEGORIES[other]}" ]]; then
    echo "### 📦 Other Changes"
    echo ""
    echo -e "${CATEGORIES[other]}"
    echo ""
fi

echo "### 🎯 User Benefits"
echo ""
echo "<!-- Describe why these changes matter to users -->"
echo ""
echo "### 🔧 Technical Details"
echo ""
echo "<!-- Add implementation specifics -->"
echo ""
echo "### 🔮 Future Plans"
echo ""
echo "<!-- What's coming next? -->"
