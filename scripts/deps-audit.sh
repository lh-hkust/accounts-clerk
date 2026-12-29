#!/usr/bin/env bash
# Read-only dependency governance audit for Hermes (offline by default).
#
# Usage:
#   scripts/deps-audit.sh [--online] [--help]
#
# Checks hermes-android/gradle/libs.versions.toml and all build.gradle.kts files:
#   - no dynamic versions (+, latest.release, SNAPSHOT)
#   - every version.ref in [libraries] / [plugins] resolves in [versions]
#   - no hardcoded dependency versions in build.gradle.kts
#   - alignment hints for agp / kotlin / ksp / sqlcipher
#   - optional reasoned exemptions in scripts/dep-exemptions.txt

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
ANDROID_DIR="$REPO_ROOT/hermes-android"
CATALOG="$ANDROID_DIR/gradle/libs.versions.toml"
EXEMPTIONS="$SCRIPT_DIR/dep-exemptions.txt"

ONLINE=false
FAILURES=0
WARNINGS=0
EXEMPT_REASON=""

usage() {
  cat <<'EOF'
Usage: scripts/deps-audit.sh [--online] [--help]

Read-only dependency governance audit (fully offline by default).
  --online  Best-effort online check for newer AGP; network errors are WARN only.
  --help    Show this help.

Exemptions: scripts/dep-exemptions.txt, one entry per line:
  coordinate#reason
If the file does not exist, it is treated as empty.

Exits 1 on any governance violation; 0 otherwise (warnings allowed).
EOF
}

ok()   { echo "[OK] $*"; }
warn() { echo "[WARN] $*"; WARNINGS=$((WARNINGS + 1)); }
fail() { echo "[FAIL] $*" >&2; FAILURES=$((FAILURES + 1)); }

while [ $# -gt 0 ]; do
  case "$1" in
    --online) ONLINE=true; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "[FAIL] Unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

echo "[deps-audit] Auditing dependencies (offline unless --online is given)..."

if [ ! -f "$CATALOG" ]; then
  echo "[FAIL] Version catalog missing: $CATALOG" >&2
  exit 1
fi

TMP_BASE="${TMPDIR:-/tmp}"
if command -v cygpath >/dev/null 2>&1; then
  TMP_BASE="$(cygpath -u "$TMP_BASE" 2>/dev/null || printf '%s' "$TMP_BASE")"
fi
TMP_PARSED="$(mktemp "$TMP_BASE/hermes-toml.XXXXXX")"
TMP_KEYS="$(mktemp "$TMP_BASE/hermes-version-keys.XXXXXX")"
TMP_REFS="$(mktemp "$TMP_BASE/hermes-version-refs.XXXXXX")"
TMP_FILES="$(mktemp "$TMP_BASE/hermes-gradle-files.XXXXXX")"
trap 'rm -f "$TMP_PARSED" "$TMP_KEYS" "$TMP_REFS" "$TMP_FILES"' EXIT

awk '
  /^[[:space:]]*\[[^]]+\][[:space:]]*$/ {
    section = $0
    gsub(/^[[:space:]]*\[[[:space:]]*|[[:space:]]*\][[:space:]]*$/, "", section)
    next
  }
  /^[[:space:]]*#/ || /^[[:space:]]*$/ { next }
  {
    line = $0
    sub(/[[:space:]]*#.*/, "", line)
    if (line ~ /=/) {
      key = line
      sub(/[[:space:]]*=.*/, "", key)
      gsub(/^[[:space:]]+|[[:space:]]+$/, "", key)
      val = line
      sub(/^[^=]*=/, "", val)
      gsub(/^[[:space:]]+|[[:space:]]+$/, "", val)
      gsub(/^"|"$/, "", val)
      print section "|" key "|" val
    }
  }
' "$CATALOG" > "$TMP_PARSED"

check_dynamic() {
  local name="$1" value="$2" where="$3"
  if printf '%s' "$value" | grep -Eiq '\+|latest\.release|snapshot'; then
    fail "Dynamic or unstable version in $where: '$name = $value' (use a fixed SemVer in [versions])"
    return 1
  fi
  return 0
}

VERSION_COUNT=0
LIB_COUNT=0
PLUGIN_COUNT=0
while IFS='|' read -r section key value; do
  case "$section" in
    versions)
      VERSION_COUNT=$((VERSION_COUNT + 1))
      check_dynamic "$key" "$value" "[versions]" || true
      printf '%s\n' "$key" >> "$TMP_KEYS"
      ;;
    libraries|plugins)
      if [ "$section" = "libraries" ]; then LIB_COUNT=$((LIB_COUNT + 1)); else PLUGIN_COUNT=$((PLUGIN_COUNT + 1)); fi
      ref="$(printf '%s' "$value" | sed -n 's/.*version\.ref[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p')"
      if [ -n "$ref" ]; then
        printf '%s|%s|%s\n' "$section" "$key" "$ref" >> "$TMP_REFS"
      else
        inline="$(printf '%s' "$value" | sed -n 's/.*version[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p')"
        if [ -n "$inline" ]; then
          warn "Inline version in [$section] '$key' = '$inline'; move it to [versions] and use version.ref"
          check_dynamic "$key" "$inline" "[$section]" || true
        fi
      fi
      ;;
  esac
done < "$TMP_PARSED"

ok "Version catalog parsed: $VERSION_COUNT versions, $LIB_COUNT libraries, $PLUGIN_COUNT plugins."

while IFS='|' read -r section key ref; do
  if ! grep -Fxq "$ref" "$TMP_KEYS"; then
    fail "[$section] '$key' references unknown version.ref '$ref' (not defined in [versions])"
  fi
done < "$TMP_REFS"
if [ "$FAILURES" -eq 0 ]; then
  ok "All version.ref entries resolve in [versions]."
fi

# Reasoned exemption ledger (optional).
if [ -f "$EXEMPTIONS" ]; then
  ok "Exemptions ledger -> $EXEMPTIONS"
  while IFS= read -r raw || [ -n "$raw" ]; do
    raw="$(printf '%s' "$raw" | tr -d '\r')"
    case "$raw" in ''|'#'*) continue ;; esac
    coordinate="${raw%%#*}"
    reason="${raw#*#}"
    if [ -z "$coordinate" ] || [ -z "$reason" ] || [ "$reason" = "$coordinate" ]; then
      fail "Invalid exemption line (expected coordinate#reason): $raw"
    fi
  done < "$EXEMPTIONS"
else
  echo "[INFO] No exemptions ledger at $EXEMPTIONS (treated as empty)."
fi

is_exempted() {
  local line="$1" raw coordinate reason
  [ -f "$EXEMPTIONS" ] || return 1
  while IFS= read -r raw || [ -n "$raw" ]; do
    raw="$(printf '%s' "$raw" | tr -d '\r')"
    case "$raw" in ''|'#'*) continue ;; esac
    coordinate="${raw%%#*}"
    reason="${raw#*#}"
    if [ -n "$coordinate" ] && printf '%s' "$line" | grep -Fq "$coordinate"; then
      EXEMPT_REASON="$reason"
      return 0
    fi
  done < "$EXEMPTIONS"
  return 1
}

# Hardcoded dependency versions in build.gradle.kts (Maven coordinates or
# explicit plugin/dependency version literals). Catalog refs, project(),
# platform(), SDK levels and jvmTarget are intentionally not matched.
HARDCODED_RE='"[A-Za-z0-9_.-]+:[A-Za-z0-9_.-]+:[0-9][^"]*"|version[[:space:]]*=[[:space:]]*"[0-9][^"]*"|version[[:space:]]+"[0-9][^"]*"'
find "$ANDROID_DIR" -name 'build.gradle.kts' -not -path '*/build/*' | sort > "$TMP_FILES"
HITS=0
while IFS= read -r file; do
  REL="${file#"$REPO_ROOT"/}"
  while IFS= read -r hit; do
    [ -n "$hit" ] || continue
    HITS=$((HITS + 1))
    if is_exempted "$hit"; then
      warn "Exempted hardcoded version in $REL: $hit (reason: $EXEMPT_REASON)"
    else
      fail "Hardcoded dependency version in $REL: $hit (use the version catalog SSOT)"
    fi
  done < <(grep -nE "$HARDCODED_RE" "$file" || true)
done < "$TMP_FILES"
if [ "$HITS" -eq 0 ]; then
  ok "No hardcoded dependency versions in build.gradle.kts files."
fi

# Alignment hints for known components (informational, never auto-modified).
get_version() {
  sed -n "s/^[[:space:]]*$1[[:space:]]*=[[:space:]]*\"\([^\"]*\)\".*/\1/p" "$CATALOG" | head -1
}
AGP_VERSION="$(get_version agp)"
KOTLIN_VERSION="$(get_version kotlin)"
KSP_VERSION="$(get_version ksp)"
SQLCIPHER_VERSION="$(get_version sqlcipher)"
SQLITE_VERSION="$(get_version sqlite)"
WRAPPER_PROPS="$ANDROID_DIR/gradle/wrapper/gradle-wrapper.properties"
GRADLE_VERSION="$(sed -n 's/.*gradle-\([0-9][0-9.]*\)-bin\.zip.*/\1/p' "$WRAPPER_PROPS" | head -1)"

echo "[deps-audit] Alignment hints:"
if [ -n "$AGP_VERSION" ] && [ -n "$GRADLE_VERSION" ]; then
  case "$AGP_VERSION" in
    8.9.*)
      case "$GRADLE_VERSION" in
        8.11.*) echo "[OK] AGP $AGP_VERSION matches Gradle $GRADLE_VERSION (8.11.x required)." ;;
        *) warn "AGP $AGP_VERSION officially requires Gradle 8.11.x; wrapper is Gradle $GRADLE_VERSION (compatibility risk; versions are NOT auto-changed)." ;;
      esac
      ;;
    *) echo "[INFO] AGP $AGP_VERSION with Gradle $GRADLE_VERSION: verify compatibility in the AGP release notes." ;;
  esac
fi
if [ -n "$KOTLIN_VERSION" ] && [ -n "$KSP_VERSION" ]; then
  case "$KSP_VERSION" in
    "$KOTLIN_VERSION"-*) echo "[OK] Kotlin $KOTLIN_VERSION and KSP $KSP_VERSION share the same Kotlin base version." ;;
    *) warn "Kotlin $KOTLIN_VERSION and KSP $KSP_VERSION may be misaligned; verify the KSP release mapping." ;;
  esac
fi
if [ -n "$SQLCIPHER_VERSION" ]; then
  warn "SQLCipher $SQLCIPHER_VERSION (with androidx.sqlite $SQLITE_VERSION): verify encryption/ABI compatibility before upgrading either library."
fi

if [ "$ONLINE" = true ]; then
  echo "[deps-audit] --online: best-effort check for a newer AGP release..."
  if command -v curl >/dev/null 2>&1; then
    LATEST_AGP="$(curl -fsSL --max-time 10 'https://dl.google.com/dl/android/maven2/com/android/tools/build/gradle/maven-metadata.xml' 2>/dev/null | sed -n 's/.*<latest>\(.*\)<\/latest>.*/\1/p' | head -1 || true)"
    if [ -n "$LATEST_AGP" ]; then
      if [ -n "$AGP_VERSION" ] && [ "$LATEST_AGP" != "$AGP_VERSION" ]; then
        warn "Online check: latest AGP is $LATEST_AGP, catalog pins $AGP_VERSION (review before upgrading)."
      else
        echo "[OK] Online check: AGP $AGP_VERSION appears current."
      fi
    else
      warn "Online check returned no metadata; offline verdict is unchanged."
    fi
  else
    warn "curl not available; online check skipped."
  fi
fi

echo ""
if [ "$FAILURES" -gt 0 ]; then
  echo "[FAIL] deps-audit failed: $FAILURES violation(s), $WARNINGS warning(s)." >&2
  exit 1
fi
echo "[OK] deps-audit passed ($WARNINGS warning(s))."
