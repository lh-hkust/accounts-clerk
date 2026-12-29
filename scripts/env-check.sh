#!/usr/bin/env bash
# Environment check for Hermes (Android Gradle project).
#
# Usage:
#   scripts/env-check.sh [--help]
#
# Checks git, JDK (>= 17), Android SDK, Gradle wrapper and version catalog.
# Reports [OK] / [WARN] / [FAIL] per item and exits 1 when any critical item
# is missing. Can be invoked from any directory inside the repository.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
ANDROID_DIR="$REPO_ROOT/hermes-android"

FAILURES=0
WARNINGS=0

usage() {
  cat <<'EOF'
Usage: scripts/env-check.sh [--help]

Check the local toolchain required by hermes-android.
  - git, java and javac (>= 17)
  - Android SDK via ANDROID_HOME, ANDROID_SDK_ROOT or local.properties sdk.dir
  - SDK platform-tools / platforms / build-tools directories
  - hermes-android/gradlew executable, wrapper jar and version catalog

Exit codes:
  0  No critical failures (warnings may be present)
  1  At least one critical check failed
  2  Invalid usage
EOF
}

ok()   { echo "[OK] $*"; }
warn() { echo "[WARN] $*"; WARNINGS=$((WARNINGS + 1)); }
fail() { echo "[FAIL] $*" >&2; FAILURES=$((FAILURES + 1)); }

case "${1:-}" in
  -h|--help) usage; exit 0 ;;
  "") ;;
  *) echo "[FAIL] Unknown option: $1" >&2; usage >&2; exit 2 ;;
esac

to_posix_path() {
  if command -v cygpath >/dev/null 2>&1; then
    cygpath -u "$1" 2>/dev/null || printf '%s' "$1"
  else
    printf '%s' "$1"
  fi
}

extract_major() {
  local version="$1"
  local major
  major="$(printf '%s\n' "$version" | sed -n 's/^1\.\([0-9][0-9]*\).*/\1/p' | head -1)"
  if [ -z "$major" ]; then
    major="$(printf '%s\n' "$version" | sed -n 's/^\"\{0,1\}\([0-9][0-9]*\).*/\1/p' | head -1)"
  fi
  printf '%s' "$major"
}

read_sdk_from_local_properties() {
  local props="$ANDROID_DIR/local.properties"
  [ -f "$props" ] || return 0
  local line value
  line="$(grep -E '^[[:space:]]*sdk\.dir[[:space:]]*=' "$props" | tail -1 || true)"
  [ -n "$line" ] || return 0
  value="${line#*=}"
  value="$(printf '%s' "$value" | tr -d '\r' | sed \
    -e 's/^[[:space:]]*//' \
    -e 's/[[:space:]]*$//' \
    -e 's/\\:/:/g' \
    -e 's/\\\\/\\/g')"
  to_posix_path "$value"
}

echo "[env-check] Checking Hermes development environment..."
echo "[env-check] Repository root: $REPO_ROOT"

# 1. git
if command -v git >/dev/null 2>&1; then
  ok "git -> $(git --version)"
else
  fail "git not found in PATH"
fi

if git -C "$REPO_ROOT" rev-parse --show-toplevel >/dev/null 2>&1; then
  ok "git repository detected"
else
  fail "Not a git repository: $REPO_ROOT"
fi

# 2. java / javac
check_java() {
  local tool="$1" version="$2" major
  if [ -z "$version" ]; then
    fail "$tool not found in PATH (install JDK >= 17)"
    return
  fi
  major="$(extract_major "$version")"
  if [ -z "$major" ]; then
    fail "Could not determine $tool major version from '$version'"
  elif [ "$major" -lt 17 ]; then
    fail "$tool major version $major is below the required 17 ($version)"
  else
    ok "$tool -> $version (major $major, >= 17)"
    if [ "$major" -gt 17 ]; then
      warn "$tool major $major differs from the project/CI JDK 17 target; AGP 8.9.1 builds are validated on JDK 17"
    fi
  fi
}

JAVA_VERSION=""
JAVAC_VERSION=""
if command -v java >/dev/null 2>&1; then
  JAVA_VERSION="$(java -version 2>&1 | sed -n '1s/.*version "\([^"]*\)".*/\1/p' | head -1)"
fi
if command -v javac >/dev/null 2>&1; then
  JAVAC_VERSION="$(javac -version 2>&1 | sed -n '1s/^javac \([^ ]*\).*/\1/p' | head -1)"
fi
check_java java "$JAVA_VERSION"
check_java javac "$JAVAC_VERSION"

# 3. Android SDK (ANDROID_HOME -> ANDROID_SDK_ROOT -> hermes-android/local.properties)
SDK_PATH=""
SDK_SOURCE=""
if [ -n "${ANDROID_HOME:-}" ]; then
  SDK_PATH="$(to_posix_path "$ANDROID_HOME")"
  SDK_SOURCE="ANDROID_HOME"
elif [ -n "${ANDROID_SDK_ROOT:-}" ]; then
  SDK_PATH="$(to_posix_path "$ANDROID_SDK_ROOT")"
  SDK_SOURCE="ANDROID_SDK_ROOT"
elif [ -f "$ANDROID_DIR/local.properties" ]; then
  SDK_PATH="$(read_sdk_from_local_properties)"
  if [ -n "$SDK_PATH" ]; then
    SDK_SOURCE="hermes-android/local.properties (sdk.dir)"
    warn "ANDROID_HOME and ANDROID_SDK_ROOT are unset; SDK detected from local.properties only"
  fi
fi

if [ -z "$SDK_PATH" ]; then
  fail "Android SDK not found: set ANDROID_HOME or ANDROID_SDK_ROOT, or sdk.dir in hermes-android/local.properties"
elif [ ! -d "$SDK_PATH" ]; then
  fail "Android SDK directory does not exist: $SDK_PATH (source: $SDK_SOURCE)"
else
  ok "Android SDK -> $SDK_PATH (source: $SDK_SOURCE)"
  for dir in platform-tools platforms build-tools; do
    if [ -d "$SDK_PATH/$dir" ]; then
      ok "ANDROID_HOME/$dir -> present"
    else
      fail "Required SDK directory missing: $SDK_PATH/$dir"
    fi
  done
  if [ -d "$SDK_PATH/platforms/android-36" ]; then
    ok "compileSdk platform android-36 -> present"
  else
    warn "compileSdk platform android-36 not found under $SDK_PATH/platforms"
  fi
  if [ -d "$SDK_PATH/build-tools/37.0.0" ]; then
    ok "buildToolsVersion 37.0.0 -> present"
  else
    warn "buildToolsVersion 37.0.0 not found under $SDK_PATH/build-tools"
  fi
fi

# 4. Gradle wrapper and version catalog
GRADLEW="$ANDROID_DIR/gradlew"
if [ -f "$GRADLEW" ] && [ -x "$GRADLEW" ]; then
  ok "Gradle wrapper -> $GRADLEW (executable)"
else
  fail "Gradle wrapper missing or not executable: $GRADLEW"
fi

WRAPPER_JAR="$ANDROID_DIR/gradle/wrapper/gradle-wrapper.jar"
if [ -f "$WRAPPER_JAR" ]; then
  ok "Gradle wrapper jar -> present"
else
  fail "Gradle wrapper jar missing: $WRAPPER_JAR (./gradlew cannot start; restore the jar from the Gradle distribution)"
fi

WRAPPER_PROPS="$ANDROID_DIR/gradle/wrapper/gradle-wrapper.properties"
if [ -f "$WRAPPER_PROPS" ] && grep -q '^distributionUrl=' "$WRAPPER_PROPS"; then
  ok "Gradle distributionUrl -> $(sed -n 's/^distributionUrl=//p' "$WRAPPER_PROPS" | head -1)"
else
  fail "Gradle distributionUrl missing in $WRAPPER_PROPS"
fi

CATALOG="$ANDROID_DIR/gradle/libs.versions.toml"
if [ -f "$CATALOG" ]; then
  ok "Version catalog -> $CATALOG"
else
  fail "Version catalog missing: $CATALOG"
fi

echo ""
if [ "$FAILURES" -gt 0 ]; then
  echo "[FAIL] env-check failed: $FAILURES critical check(s) failed, $WARNINGS warning(s)." >&2
  exit 1
fi
echo "[OK] env-check passed ($WARNINGS warning(s))."
