#!/usr/bin/env bash
# Deploy Helio server to the home-lab host over SSH (Docker Compose build-on-host).
# Default target: user.local : ~/helio : port 8081 (helio.example.com).
#
# Usage:
#   scripts/deploy_server.sh                 # sync code + rebuild + up + healthcheck
#   scripts/deploy_server.sh --sync-env      # also copy local .env (secrets) to the host
#   scripts/deploy_server.sh --status        # remote compose ps + tail logs
#   scripts/deploy_server.sh --logs          # follow remote logs
#   HELIO_HOST=... HELIO_REMOTE=... SERVER_PORT=... scripts/deploy_server.sh
set -euo pipefail
cd "$(dirname "$0")/.."

HOST="${HELIO_HOST:-user.local}"
REMOTE="${HELIO_REMOTE:-helio}"          # under ~
PORT="${SERVER_PORT:-8081}"
RSH() { ssh -o BatchMode=yes -o ConnectTimeout=8 "$HOST" "$@"; }

case "${1:-}" in
  --status) RSH "cd ~/$REMOTE && docker compose ps && echo '--- logs ---' && docker compose logs --tail=30 server"; exit 0 ;;
  --logs)   RSH "cd ~/$REMOTE && docker compose logs -f server"; exit 0 ;;
esac

SYNC_ENV=0
for a in "$@"; do [ "$a" = "--sync-env" ] && SYNC_ENV=1; done

echo "==> host=$HOST dir=~/$REMOTE port=$PORT (tunnel: helio.example.com)"
RSH "mkdir -p ~/$REMOTE/data ~/$REMOTE/server"

# 1) sync server code (never clobber host secrets / local venv / data / tests)
rsync -az --delete \
  --exclude '.venv' --exclude '__pycache__' --exclude '*.pyc' \
  --exclude 'tests' --exclude 'data' --exclude '*.db' --exclude '.env' \
  server/ "$HOST:$REMOTE/server/"
rsync -az docker-compose.yml "$HOST:$REMOTE/docker-compose.yml"

if [ "$SYNC_ENV" = 1 ]; then
  [ -f .env ] || { echo "no local .env to sync"; exit 1; }
  rsync -az .env "$HOST:$REMOTE/.env"
  RSH "chmod 600 ~/$REMOTE/.env"
  echo "synced .env"
fi
if ! RSH "test -f ~/$REMOTE/.env"; then
  echo "WARN: no ~/.env on host — run once:  scripts/deploy_server.sh --sync-env"
fi

# 2) build + start (SERVER_PORT passed inline wins for compose interpolation)
echo "==> build + up"
RSH "cd ~/$REMOTE && SERVER_PORT=$PORT docker compose up -d --build"

# 3) health
echo "==> healthcheck"
ok=0
for _ in $(seq 1 30); do
  if RSH "curl -sf localhost:$PORT/healthz >/dev/null 2>&1"; then ok=1; break; fi
  sleep 2
done
RSH "cd ~/$REMOTE && docker compose ps"
if [ "$ok" = 1 ]; then
  echo "OK  LAN  http://helio.local:$PORT"
  echo "OK  WAN  https://helio.example.com   (existing tunnel)"
else
  echo "NOT healthy; recent logs:"
  RSH "cd ~/$REMOTE && docker compose logs --tail=40 server"; exit 1
fi
