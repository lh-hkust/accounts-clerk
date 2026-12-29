#!/usr/bin/env bash
# Restore a signing keystore from base64 without exposing the secret in logs
# or process arguments.
#
# Usage:
#   KEYSTORE_BASE64="<base64>" scripts/restore-keystore.sh [--env] [output_path]
#   scripts/restore-keystore.sh --stdin [output_path]
#
# The keystore is never passed as a positional argument (that would leak it
# into shell history and `ps`). Output defaults to a temporary file outside
# the repository and is written with mode 600. CI release builds decode
# KEYSTORE_BASE64 directly in hermes-android/app/build.gradle.kts, so this
# helper is intentionally not used by CI and refuses to write inside the repo.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

usage() {
  cat <<'EOF'
Usage:
  KEYSTORE_BASE64="<base64>" scripts/restore-keystore.sh [--env] [output_path]
  scripts/restore-keystore.sh --stdin [output_path]

Options:
  --env     Read the base64 payload from KEYSTORE_BASE64 (default).
  --stdin   Read the base64 payload from standard input.
  --help    Show this help.

The output path defaults to a temporary directory outside the repository and
must be outside this repository (to avoid committing secrets and to avoid
conflicting with CI, which decodes KEYSTORE_BASE64 in app/build.gradle.kts).
The file is created with umask 077 and chmod 600. The secret is never echoed.
EOF
}

MODE=""
OUTPUT_PATH=""
while [ $# -gt 0 ]; do
  case "$1" in
    --env)   MODE="env"; shift ;;
    --stdin) MODE="stdin"; shift ;;
    -h|--help) usage; exit 0 ;;
    *)
      # Accept a filesystem path only; never accept or echo a raw base64 payload.
      if [[ "$1" == */* || "$1" == *\\* || "$1" == *.jks || "$1" == *.keystore ]]; then
        if [ -n "$OUTPUT_PATH" ]; then
          echo "[FAIL] Too many positional arguments." >&2
          exit 2
        fi
        OUTPUT_PATH="$1"
        shift
      else
        echo "[FAIL] Unexpected argument: the base64 keystore must NOT be passed on the command line." >&2
        echo "[FAIL] Use KEYSTORE_BASE64=<base64> with --env, or pipe the payload with --stdin." >&2
        usage >&2
        exit 2
      fi
      ;;
  esac
done
if [ -z "$MODE" ]; then
  MODE="env"
fi
if [ -z "$OUTPUT_PATH" ]; then
  TMP_BASE="${TMPDIR:-/tmp}"
  if command -v cygpath >/dev/null 2>&1; then
    TMP_BASE="$(cygpath -u "$TMP_BASE" 2>/dev/null || printf '%s' "$TMP_BASE")"
  fi
  OUTPUT_PATH="$TMP_BASE/hermes-release-keystore.jks"
fi

# Resolve the target path without requiring the file to exist.
OUTPUT_DIR="$(cd "$(dirname "$OUTPUT_PATH")" 2>/dev/null && pwd || true)"
if [ -z "$OUTPUT_DIR" ]; then
  echo "[FAIL] Output directory does not exist: $(dirname "$OUTPUT_PATH")" >&2
  exit 1
fi
OUTPUT_PATH="$OUTPUT_DIR/$(basename "$OUTPUT_PATH")"

case "$OUTPUT_PATH" in
  "$REPO_ROOT"|"$REPO_ROOT"/*)
    echo "[FAIL] Refusing to write a keystore inside the repository: $OUTPUT_PATH" >&2
    echo "[FAIL] Write outside the repo; CI does not use this script (app/build.gradle.kts decodes KEYSTORE_BASE64 directly)." >&2
    exit 1
    ;;
esac

umask 077

if [ "$MODE" = "env" ]; then
  if [ -z "${KEYSTORE_BASE64:-}" ]; then
    echo "[FAIL] KEYSTORE_BASE64 is empty or not set." >&2
    echo "[FAIL] Pass it via environment variable (never as a command-line argument)." >&2
    exit 1
  fi
  if ! printf '%s' "$KEYSTORE_BASE64" | base64 -d > "$OUTPUT_PATH" 2>/dev/null; then
    rm -f "$OUTPUT_PATH"
    echo "[FAIL] Failed to decode KEYSTORE_BASE64; verify the value is valid base64." >&2
    exit 1
  fi
else
  if ! base64 -d > "$OUTPUT_PATH" 2>/dev/null; then
    rm -f "$OUTPUT_PATH"
    echo "[FAIL] Failed to decode base64 from stdin." >&2
    exit 1
  fi
fi

if [ ! -s "$OUTPUT_PATH" ]; then
  rm -f "$OUTPUT_PATH"
  echo "[FAIL] Decoded keystore is empty." >&2
  exit 1
fi

chmod 600 "$OUTPUT_PATH"
ACTUAL_MODE="$(stat -c '%a' "$OUTPUT_PATH" 2>/dev/null || echo unknown)"
echo "[OK] Keystore restored to $OUTPUT_PATH (size: $(wc -c < "$OUTPUT_PATH") bytes, chmod 600 applied, observed mode: $ACTUAL_MODE)."
echo "[OK] Secret value was not echoed to the log or command line."
