#!/usr/bin/env bash
# Prefetch Gradle dependencies for hermes-android (read-only resolution).
#
# Usage:
#   scripts/install-deps.sh [--offline] [--help]
#
# Runs env-check first, then `./gradlew --version` and `./gradlew dependencies`.
# Does not install system packages and does not modify the version catalog.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
ANDROID_DIR="$REPO_ROOT/hermes-android"

OFFLINE=false

usage() {
  cat <<'EOF'
Usage: scripts/install-deps.sh [--offline] [--help]

Verify the environment and prefetch Gradle dependencies via the wrapper:
  scripts/env-check.sh
  ./gradlew --version
  ./gradlew dependencies --no-daemon   (with --offline when requested)

Options:
  --offline  Pass --offline to Gradle; fails clearly if the cache is incomplete.
  --help     Show this help.

No system packages are installed; hermes-android/gradle/libs.versions.toml is
never modified. Exits 1 if the environment check or Gradle resolution fails.
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --offline) OFFLINE=true; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "[FAIL] Unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

echo "[install-deps] Running environment check..."
if ! "$SCRIPT_DIR/env-check.sh"; then
  echo "[FAIL] Environment check failed; stopping before Gradle dependency resolution." >&2
  exit 1
fi

cd "$ANDROID_DIR"

echo "[install-deps] Checking Gradle wrapper..."
if ! ./gradlew --version; then
  echo "[FAIL] ./gradlew --version failed. The wrapper cannot start; check the wrapper jar, distributionUrl and JDK." >&2
  exit 1
fi

GRADLE_ARGS=(dependencies --no-daemon)
if [ "$OFFLINE" = true ]; then
  GRADLE_ARGS+=(--offline)
fi

echo "[install-deps] Resolving dependencies: ./gradlew ${GRADLE_ARGS[*]}"
if ! ./gradlew "${GRADLE_ARGS[@]}"; then
  echo "[FAIL] Dependency resolution failed." >&2
  if [ "$OFFLINE" = true ]; then
    echo "[FAIL] --offline was requested: required artifacts are missing from the local Gradle cache. Re-run without --offline when network access is available." >&2
  else
    echo "[FAIL] Check Android SDK installation, network/mirror access and the version catalog." >&2
  fi
  exit 1
fi

echo "[OK] install-deps completed (read-only dependency resolution)."
