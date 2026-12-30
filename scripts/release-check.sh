#!/usr/bin/env bash
# Mechanical release readiness check for Hermes (checks only; never tags).
#
# Usage:
#   scripts/release-check.sh [--skip-gate] [--help]
#
# Commit audit lower bound: latest vX.Y.Z tag, or .release-baseline for the
# initial release (see docs/reference/release-policy.md).

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

SKIP_GATE=false

usage() {
  cat <<'EOF'
Usage: scripts/release-check.sh [--skip-gate] [--help]

Mechanical release checks (read-only; no tags or files are created):
  - current branch is main, working tree is clean
  - latest tag (if any) matches vMAJOR.MINOR.PATCH
  - every commit since the latest tag (or .release-baseline before the first tag)
    is an English Conventional Commit (<=72)
  - CHANGELOG.md keeps [Unreleased] and has a non-empty archived version section
  - scripts/gate.sh --release (unless --skip-gate)

On success, prints a suggested SemVer and the manual release commands
referencing docs/how-to/cut-a-release.md. This script never creates a tag.
EOF
}

fail() { echo "[FAIL] $*" >&2; exit 1; }

while [ $# -gt 0 ]; do
  case "$1" in
    --skip-gate) SKIP_GATE=true; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "[FAIL] Unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

is_conventional() {
  local subject="$1"
  local cc_re='^(feat|fix|docs|style|refactor|perf|test|build|ci|chore|revert)(\([a-z0-9][a-z0-9._/-]*\))?!?: [A-Za-z0-9]'
  [ "${#subject}" -le 72 ] || return 1
  if LC_ALL=C printf '%s\n' "$subject" | grep -q '[^ -~]'; then
    return 1
  fi
  printf '%s\n' "$subject" | grep -Eq "$cc_re"
}

changelog_release_ready() {
  local changelog="$REPO_ROOT/CHANGELOG.md"
  [ -f "$changelog" ] || return 1
  awk '
    /^##[[:space:]]+\[Unreleased\]/ { unreleased = 1 }
    /^##[[:space:]]+\[[0-9]+\.[0-9]+\.[0-9]+\][[:space:]]+-[[:space:]]+[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]/ { in_version = 1; next }
    /^##[[:space:]]+/ { in_version = 0 }
    in_version && NF > 0 && $0 !~ /^[[:space:]]*#/ { content = 1 }
    END { exit(unreleased && content ? 0 : 1) }
  ' "$changelog"
}

echo "[release-check] Starting mechanical release checks..."

BRANCH="$(git -C "$REPO_ROOT" rev-parse --abbrev-ref HEAD)"
if [ "$BRANCH" != "main" ]; then
  fail "Release checks require branch 'main', found '$BRANCH'."
fi
echo "[OK] On branch main."

STATUS="$(git -C "$REPO_ROOT" status --porcelain)"
if [ -n "$STATUS" ]; then
  echo "[FAIL] Working tree is not clean:" >&2
  printf '%s\n' "$STATUS" >&2
  exit 1
fi
echo "[OK] Working tree is clean."

LAST_TAG="$(git -C "$REPO_ROOT" describe --tags --abbrev=0 2>/dev/null || true)"
TAG_RE='^v[0-9]+\.[0-9]+\.[0-9]+$'
if [ -n "$LAST_TAG" ]; then
  if ! printf '%s\n' "$LAST_TAG" | grep -Eq "$TAG_RE"; then
    fail "Latest tag '$LAST_TAG' is not a valid vMAJOR.MINOR.PATCH SemVer tag."
  fi
  echo "[OK] Latest tag -> $LAST_TAG"
else
  echo "[OK] No existing tag (first release candidate)."
fi

BASELINE_FILE="$REPO_ROOT/.release-baseline"
if [ -n "$LAST_TAG" ]; then
  COMMIT_RANGE="${LAST_TAG}..HEAD"
elif [ -f "$BASELINE_FILE" ]; then
  BASELINE="$(grep -E '^[0-9a-f]{40}$' "$BASELINE_FILE" | head -n 1 || true)"
  if [ -z "$BASELINE" ] || ! git -C "$REPO_ROOT" merge-base --is-ancestor "$BASELINE" HEAD; then
    fail "Invalid or non-ancestor first-release baseline in .release-baseline."
  fi
  COMMIT_RANGE="${BASELINE}..HEAD"
  echo "[INFO] First release: auditing commits after baseline ${BASELINE:0:7} (pre-governance history grandfathered)."
else
  COMMIT_RANGE="HEAD"
fi
SUBJECTS="$(git -C "$REPO_ROOT" log "$COMMIT_RANGE" --pretty=%s)"
if [ -z "$SUBJECTS" ]; then
  fail "No commits found in range '$COMMIT_RANGE'."
fi

BAD=0
while IFS= read -r subject; do
  [ -n "$subject" ] || continue
  if ! is_conventional "$subject"; then
    echo "[FAIL] Non-conforming commit since ${LAST_TAG:-repository start}: '$subject'" >&2
    BAD=$((BAD + 1))
  fi
done <<< "$SUBJECTS"
if [ "$BAD" -gt 0 ]; then
  fail "$BAD commit(s) are not English Conventional Commits (<=72 chars)."
fi
echo "[OK] All commits in ${COMMIT_RANGE} are English Conventional Commits."

if ! changelog_release_ready; then
  fail "CHANGELOG.md must keep [Unreleased] and have a non-empty archived '## [X.Y.Z] - YYYY-MM-DD' section."
fi
echo "[OK] CHANGELOG.md has [Unreleased] and an archived version section."

if [ "$SKIP_GATE" = true ]; then
  echo "[WARN] --skip-gate: scripts/gate.sh --release was skipped."
else
  echo "[release-check] Running scripts/gate.sh --release ..."
  "$SCRIPT_DIR/gate.sh" --release || fail "scripts/gate.sh --release failed."
fi

# Suggest the next SemVer from the commit range (major/minor/patch).
if [ -z "$LAST_TAG" ]; then
  NEXT_VERSION="0.1.0"
else
  NUMERIC="${LAST_TAG#v}"
  MAJOR="$(printf '%s' "$NUMERIC" | cut -d. -f1)"
  MINOR="$(printf '%s' "$NUMERIC" | cut -d. -f2)"
  PATCH="$(printf '%s' "$NUMERIC" | cut -d. -f3)"
  BODIES="$(git -C "$REPO_ROOT" log "$COMMIT_RANGE" --pretty=%B)"
  if printf '%s\n' "$SUBJECTS" | grep -Eq '^[a-z][a-z0-9-]*(\([^)]*\))?!:' \
     || printf '%s\n' "$BODIES" | grep -q 'BREAKING CHANGE'; then
    MAJOR=$((MAJOR + 1)); MINOR=0; PATCH=0
  elif printf '%s\n' "$SUBJECTS" | grep -Eq '^feat(\([^)]*\))?:'; then
    MINOR=$((MINOR + 1)); PATCH=0
  else
    PATCH=$((PATCH + 1))
  fi
  NEXT_VERSION="${MAJOR}.${MINOR}.${PATCH}"
fi

echo ""
echo "[OK] Suggested next version: v${NEXT_VERSION}"
echo "[INFO] Manual release procedure (see docs/how-to/cut-a-release.md):"
echo "  1. Move [Unreleased] entries into a new ## [${NEXT_VERSION}] section and commit on main."
echo "  2. git tag -a v${NEXT_VERSION} -m \"Release v${NEXT_VERSION}\""
echo "  3. git push origin v${NEXT_VERSION}"
echo "  4. The tag-triggered release workflow builds signed APKs and creates the GitHub Release."
echo "[INFO] This script did not create a tag or modify any file."
