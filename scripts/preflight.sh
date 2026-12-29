#!/usr/bin/env bash
# Pre-commit preflight for Hermes.
#
# Usage:
#   scripts/preflight.sh [--help]
#
# Rejects direct commits on main, detached HEAD, off-convention branch names
# and staged secrets; warns when not working inside .worktrees/; runs the real
# ktlintCheck and test Gradle tasks. Never fakes a passing lint task.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
ANDROID_DIR="$REPO_ROOT/hermes-android"

usage() {
  cat <<'EOF'
Usage: scripts/preflight.sh [--help]

Checks performed (any failure stops with a non-zero exit code):
  1. Not on main; not detached HEAD; branch matches <type>/<kebab-case>
  2. WARN (not failure) when not inside a .worktrees/ worktree
  3. No staged *.jks, *.keystore or local.properties files
  4. ./gradlew ktlintCheck test --no-daemon (lint task must really exist)

Run from any directory in the repository.
EOF
}

fail() { echo "[FAIL] $*" >&2; exit 1; }

case "${1:-}" in
  -h|--help) usage; exit 0 ;;
  "") ;;
  *) echo "[FAIL] Unknown option: $1" >&2; usage >&2; exit 2 ;;
esac

echo "[preflight] Running pre-commit checks..."

# 1. Branch checks
if ! git -C "$REPO_ROOT" symbolic-ref -q HEAD >/dev/null; then
  fail "Detached HEAD is not allowed; create a <type>/<kebab-case> branch first."
fi
BRANCH="$(git -C "$REPO_ROOT" rev-parse --abbrev-ref HEAD)"
if [ "$BRANCH" = "main" ]; then
  fail "Direct development on main is forbidden; create a <type>/<kebab-case> branch (or a .worktrees/ worktree)."
fi

BRANCH_RE='^[a-z][a-z0-9-]*/[a-z0-9]+(-[a-z0-9]+)*$'
if ! printf '%s\n' "$BRANCH" | grep -Eq "$BRANCH_RE"; then
  fail "Branch '$BRANCH' does not follow <type>/<kebab-case> (for example: feat/account-vault)."
fi
echo "[OK] Branch -> $BRANCH"

# 2. Worktree recommendation (warning only)
TOPLEVEL="$(git -C "$REPO_ROOT" rev-parse --show-toplevel)"
case "$TOPLEVEL" in
  */.worktrees/*|*/'.worktrees')
    echo "[OK] Working inside a .worktrees/ worktree."
    ;;
  *)
    echo "[WARN] Not working inside .worktrees/; the project documentation recommends worktrees for parallel branches."
    ;;
esac

# 3. Staged sensitive files
STAGED="$(git -C "$REPO_ROOT" diff --cached --name-only --diff-filter=ACM)"
SENSITIVE=""
if [ -n "$STAGED" ]; then
  SENSITIVE="$(printf '%s\n' "$STAGED" | grep -Ei '(^|/)[^/]*\.(jks|keystore)$|(^|/)local\.properties$' || true)"
fi
if [ -n "$SENSITIVE" ]; then
  echo "[FAIL] Sensitive files are staged; unstage them before committing:" >&2
  printf '%s\n' "$SENSITIVE" >&2
  exit 1
fi
echo "[OK] No staged keystore / local.properties files."

# 4. Real Gradle lint and test tasks
cd "$ANDROID_DIR"
TMP_BASE="${TMPDIR:-/tmp}"
if command -v cygpath >/dev/null 2>&1; then
  TMP_BASE="$(cygpath -u "$TMP_BASE" 2>/dev/null || printf '%s' "$TMP_BASE")"
fi
LOG="$(mktemp "$TMP_BASE/hermes-preflight.XXXXXX")"
trap 'rm -f "$LOG"' EXIT

echo "[preflight] Running ./gradlew ktlintCheck test --no-daemon ..."
if ! ./gradlew ktlintCheck test --no-daemon 2>&1 | tee "$LOG"; then
  if grep -Eiq "task ['\"]ktlintCheck['\"] not found|task with name ['\"]ktlintCheck['\"] not found|could not find task ['\"]ktlintCheck['\"]" "$LOG"; then
    echo "[FAIL] ktlintCheck task is not configured in hermes-android; add the ktlint Gradle plugin using libs.versions.toml before this check can pass." >&2
  else
    echo "[FAIL] ktlintCheck / test failed; see the Gradle output above." >&2
  fi
  exit 1
fi
echo "[OK] ktlintCheck and test passed."
echo "[OK] preflight passed."
