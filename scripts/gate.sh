#!/usr/bin/env bash
# Unified quality gate for Hermes.
#
# Usage:
#   scripts/gate.sh [--release] [--help]
#
# Default: env-check -> deps-audit -> ktlintCheck test assembleDebug.
# --release adds mechanical release preconditions (clean worktree, on main,
# conventional HEAD commit, CHANGELOG [Unreleased] content, no conflicting tag).
# This script never creates tags and never modifies tracked files.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
ANDROID_DIR="$REPO_ROOT/hermes-android"

RELEASE_MODE=false

usage() {
  cat <<'EOF'
Usage: scripts/gate.sh [--release] [--help]

Default gate (short-circuits on the first failure):
  1. scripts/env-check.sh
  2. scripts/deps-audit.sh
  3. ./gradlew ktlintCheck test assembleDebug --no-daemon

With --release, additionally requires before the Gradle build:
  - clean working tree (git status --porcelain is empty)
  - current branch is main
  - HEAD commit subject is an English Conventional Commit (<= 72 chars)
  - CHANGELOG.md has a non-empty [Unreleased] section
  - no existing tag equals v<current versionName> (checked, never created)

Exit codes:
  0  Gate passed
  1  A gate step failed
  2  Invalid usage
EOF
}

fail() { echo "[FAIL] $*" >&2; exit 1; }

while [ $# -gt 0 ]; do
  case "$1" in
    --release) RELEASE_MODE=true; shift ;;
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

changelog_unreleased_has_content() {
  local changelog="$REPO_ROOT/CHANGELOG.md"
  [ -f "$changelog" ] || return 1
  awk '
    /^##[[:space:]]+\[Unreleased\]/ { in_section = 1; next }
    in_section && /^##[[:space:]]+/ { in_section = 0 }
    in_section && NF > 0 && $0 !~ /^[[:space:]]*#/ { found = 1 }
    END { exit(found ? 0 : 1) }
  ' "$changelog"
}

GATE_LABEL="default"
if [ "$RELEASE_MODE" = true ]; then
  GATE_LABEL="--release"
fi
echo "[gate] Starting unified gate ($GATE_LABEL)..."

# 1. Environment
echo "[gate] Step 1/3: env-check"
"$SCRIPT_DIR/env-check.sh" || fail "env-check failed."

# 2. Dependency governance
echo "[gate] Step 2/3: deps-audit"
"$SCRIPT_DIR/deps-audit.sh" || fail "deps-audit failed."

# 3. Release-only preconditions (short-circuit before Gradle build)
if [ "$RELEASE_MODE" = true ]; then
  echo "[gate] Release preconditions:"
  STATUS="$(git -C "$REPO_ROOT" status --porcelain)"
  if [ -n "$STATUS" ]; then
    echo "[FAIL] Working tree is not clean:" >&2
    printf '%s\n' "$STATUS" >&2
    exit 1
  fi
  echo "[OK] Working tree is clean."

  BRANCH="$(git -C "$REPO_ROOT" rev-parse --abbrev-ref HEAD)"
  if [ "$BRANCH" != "main" ]; then
    fail "Release gate requires branch 'main', found '$BRANCH'."
  fi
  echo "[OK] On branch main."

  SUBJECT="$(git -C "$REPO_ROOT" log -1 --pretty=%s)"
  if ! is_conventional "$SUBJECT"; then
    fail "Latest commit is not an English Conventional Commit (<=72 chars): '$SUBJECT'"
  fi
  echo "[OK] Latest commit subject -> $SUBJECT"

  if ! changelog_unreleased_has_content; then
    fail "CHANGELOG.md has no content under [Unreleased]."
  fi
  echo "[OK] CHANGELOG.md [Unreleased] has content."

  VERSION_NAME="${VERSION_NAME:-}"
  if [ -z "$VERSION_NAME" ]; then
    VERSION_NAME="$(sed -n 's/.*versionName[[:space:]]*=[[:space:]]*System\.getenv("VERSION_NAME")[[:space:]]*?:[[:space:]]*"\([^"]*\)".*/\1/p' "$ANDROID_DIR/app/build.gradle.kts" | head -1)"
  fi
  if [ -z "$VERSION_NAME" ]; then
    fail "Could not determine current versionName from hermes-android/app/build.gradle.kts (or VERSION_NAME)."
  fi
  if git -C "$REPO_ROOT" tag -l | grep -Fxq "v${VERSION_NAME}"; then
    fail "Tag v${VERSION_NAME} already exists and conflicts with current versionName ${VERSION_NAME}."
  fi
  echo "[OK] No conflicting tag v${VERSION_NAME} (tag not created)."
fi

# 4. Gradle build / lint / tests
echo "[gate] Step 3/3: ./gradlew ktlintCheck test assembleDebug --no-daemon"
cd "$ANDROID_DIR"
TMP_BASE="${TMPDIR:-/tmp}"
if command -v cygpath >/dev/null 2>&1; then
  TMP_BASE="$(cygpath -u "$TMP_BASE" 2>/dev/null || printf '%s' "$TMP_BASE")"
fi
LOG="$(mktemp "$TMP_BASE/hermes-gate.XXXXXX")"
trap 'rm -f "$LOG"' EXIT
if ! ./gradlew ktlintCheck test assembleDebug --no-daemon 2>&1 | tee "$LOG"; then
  if grep -Eiq "task ['\"]ktlintCheck['\"] not found|task with name ['\"]ktlintCheck['\"] not found|could not find task ['\"]ktlintCheck['\"]" "$LOG"; then
    echo "[FAIL] ktlintCheck task is not configured in hermes-android; add the ktlint Gradle plugin using libs.versions.toml before this gate can pass." >&2
  else
    echo "[FAIL] Gradle ktlintCheck / test / assembleDebug failed; see the output above." >&2
  fi
  exit 1
fi

echo "[OK] gate passed."
