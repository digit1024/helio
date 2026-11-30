#!/usr/bin/env bash
# Build the Helio Flutter web app and sync it into the server's static mount.
# After this, `docker compose up -d --build` (or deploy_server.sh) serves the
# dashboard at / alongside the API at /api/v1.
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$HOME/develop/flutter/bin:$PATH"

echo "==> flutter build web (release)"
( cd app && flutter build web --release )

echo "==> sync build/web -> server/static"
rsync -a --delete app/build/web/ server/static/
echo "done. $(find server/static -maxdepth 1 -name '*.js' -o -maxdepth 1 -name 'index.html' | wc -l) top-level assets."
