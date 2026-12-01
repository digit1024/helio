#!/usr/bin/env bash
# Deploy the Helio ESP firmware to a connected ESP8266 and (optionally) start it.
# Usage: scripts/deploy_esp.sh [port]   (default /dev/ttyUSB0)
#   Port access runs via `sg dialout` so no re-login is needed.
set -euo pipefail
cd "$(dirname "$0")/.."
PORT="${1:-/dev/ttyUSB0}"
run() { sg dialout -c "mpremote connect $PORT $*"; }

if [ ! -f esp/config.py ]; then
  echo "esp/config.py missing (holds SSID/passwords/token). Copy esp/config.example.py -> esp/config.py first." >&2
  exit 1
fi

for f in config net inverter store send wdt main; do
  run "fs cp esp/$f.py :$f.py"
  echo "pushed $f.py"
done
if [ -f esp/wificreds.py ]; then
  run "fs cp esp/wificreds.py :wificreds.py"
  echo "pushed wificreds.py (LAN credentials - kept private)"
else
  echo "note: esp/wificreds.py not found -> ESP will have no LAN password (run scripts/set_net_wifi.py)"
fi
run "fs ls"
echo
echo "Firmware on device. To start the autonomous loop:"
echo "  sg dialout -c 'mpremote connect $PORT reset'"
echo "To watch it live:"
echo "  sg dialout -c 'mpremote connect $PORT repl'"
echo "Re-run the selftest anytime:  mpremote connect $PORT run esp/selftest.py"
