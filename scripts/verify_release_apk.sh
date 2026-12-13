#!/usr/bin/env bash
# Prints who signed a release APK, so a wrong-key build is caught before it is
# shared. An APK signed with a different key cannot update an existing install.
#
# Usage: scripts/verify_release_apk.sh [path/to/app.apk] [expected-sha1]
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APK="${1:-$ROOT/build/app/outputs/flutter-apk/app-release.apk}"
EXPECTED="${2:-}"

if [[ ! -f "$APK" ]]; then
  echo "APK not found: $APK" >&2
  exit 2
fi

SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Android/Sdk}}"
APKSIGNER="$(command -v apksigner || true)"
if [[ -z "$APKSIGNER" ]]; then
  APKSIGNER="$(ls -1 "$SDK"/build-tools/*/apksigner 2>/dev/null | sort -V | tail -n 1 || true)"
fi
if [[ -z "$APKSIGNER" ]]; then
  echo "apksigner not found (set ANDROID_HOME or install build-tools)." >&2
  exit 2
fi

CERTS="$("$APKSIGNER" verify --print-certs "$APK")"
DN="$(sed -n 's/^Signer #1 certificate DN: //p' <<<"$CERTS")"
SHA1="$(sed -n 's/^Signer #1 certificate SHA-1 digest: //p' <<<"$CERTS")"
SHA256="$(sed -n 's/^Signer #1 certificate SHA-256 digest: //p' <<<"$CERTS")"

echo "APK:      $APK"
echo "Signer:   $DN"
echo "SHA-1:    $SHA1"
echo "SHA-256:  $SHA256"

if [[ "$DN" == *"Android Debug"* ]]; then
  echo "NOTE: signed with the Android debug key."
fi

if [[ -n "$EXPECTED" ]]; then
  want="$(tr -d ':' <<<"$EXPECTED" | tr 'A-F' 'a-f')"
  if [[ "$SHA1" != "$want" ]]; then
    echo "MISMATCH: expected SHA-1 $want" >&2
    exit 1
  fi
  echo "OK: SHA-1 matches the expected key."
fi
