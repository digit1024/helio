#!/usr/bin/env bash
# Purge Cloudflare's cached Helio assets so the fresh build is served immediately.
# Run in YOUR terminal (token stays private):
#   CF_API_TOKEN=xxxx CF_ZONE_ID=yyyy scripts/cf_purge.sh
# Zone ID = the "example.com" zone id (Cloudflare dashboard > zone > overview, right pane).
# Token needs "Zone.Cache Purge" permission. Or just use the dashboard: Caching > Purge.
set -euo pipefail
HOST="${HELIO_HOSTNAME:-helio.example.com}"
: "${CF_API_TOKEN:?set CF_API_TOKEN}"
: "${CF_ZONE_ID:?set CF_ZONE_ID}"
curl -s -X POST "https://api.cloudflare.com/client/v4/zones/${CF_ZONE_ID}/purge_cache" \
  -H "Authorization: Bearer ${CF_API_TOKEN}" -H "Content-Type: application/json" \
  --data "{\"files\":[
    \"https://${HOST}/\",
    \"https://${HOST}/index.html\",
    \"https://${HOST}/flutter_bootstrap.js\",
    \"https://${HOST}/flutter_service_worker.js\",
    \"https://${HOST}/main.dart.js\",
    \"https://${HOST}/manifest.json\",
    \"https://${HOST}/favicon.png\"
  ]}" | python3 -m json.tool
