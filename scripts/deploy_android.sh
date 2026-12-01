#!/usr/bin/env bash
# Build Helio release APK and install+launch on the attached Android device.
# Usage:
#   scripts/deploy_android.sh            # reuse existing apk if present, else build
#   scripts/deploy_android.sh --build    # force a fresh release build
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$HOME/develop/flutter/bin:$PATH:$HOME/Android/Sdk/platform-tools:$PATH"

APK="app/build/app/outputs/flutter-apk/app-release.apk"
PKG="dev.helio"
HELIO_SERVER="${HELIO_SERVER:-http://helio.local:8081}"
FORCE_BUILD="${1:-}"

# 1) build
if [ "$FORCE_BUILD" = "--build" ] || [ ! -f "$APK" ]; then
  echo "==> flutter build apk --release (HELIO_SERVER=$HELIO_SERVER)"
  ( cd app && flutter build apk --release --dart-define=HELIO_SERVER="$HELIO_SERVER" )
else
  echo "==> using existing $APK"
fi

# 2) resolve an authorized device
DEV="$(adb devices | awk 'NR>1 && $2=="device"{print $1; exit}')"
if [ -z "$DEV" ]; then
  echo "ERROR: no authorized device." >&2
  echo "Unplug/replug the phone and tap 'Allow USB debugging' on it. Current state:" >&2
  adb devices -l >&2
  exit 1
fi
echo "==> target device: $DEV"

# 3) install (overwrite, keep data)
adb -s "$DEV" install -r "$APK"

# 4) launch
adb -s "$DEV" shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1 \
  && echo "==> launched $PKG" \
  || echo "installed; open Helio from the app drawer."
