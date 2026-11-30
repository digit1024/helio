# Helio

[![CI](https://github.com/digit1024/helio/actions/workflows/ci.yml/badge.svg)](https://github.com/digit1024/helio/actions/workflows/ci.yml)
[![Security](https://github.com/digit1024/helio/actions/workflows/security.yml/badge.svg)](https://github.com/digit1024/helio/actions/workflows/security.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

Self‑hosted solar monitoring for a **Zeversolar Evershine** inverter. A tiny
**ESP8266** reads live production directly from the inverter's Wi‑Fi logger
(no cloud required), and a **FastAPI** server stores it and serves a **Flutter**
dashboard — one codebase that runs as a web app *and* an Android app.

> Why local read? Zeversolar's ZeverCloud service was discontinued; the legacy
> ZeverCom logger has no editable server field, so it can't be repointed to the
> new SolPlanet platform. Helio sidesteps that by reading the logger's local
> `home.cgi` endpoint. See [`docs/PROTOCOL.md`](docs/PROTOCOL.md).

![Helio](app/assets/helio_icon.png)

## Features
- 🟠 **Live power gauge** (0→rated capacity) with animated readings
- 📊 **Insights**: intraday power curve, daily/monthly/yearly energy, lifetime totals
- 🌙 **Day/night awareness** — distinguishes *inverter asleep* from *scraper offline*
- 🛰️ **Scraper health**: last heartbeat, Wi‑Fi RSSI, free heap, uptime, restarts
- 🔌 **Offline‑tolerant**: the ESP buffers readings to flash and resends on reconnect
- 🔒 **Auth**: JWT for the app, a static token for ingestion, optional Cloudflare Access
- 📱 **One codebase** → web dashboard + Android APK

## Architecture
```
Inverter ──(RS485)── ZeverCom WiFi logger
                          │  (its own AP, e.g. ZEVERSOLAR-XXXX)
                          ▼
                    ESP8266 (MicroPython)   ── reads home.cgi, buffers, resends
                          │  (joins your home Wi‑Fi)
                          ▼
                    FastAPI + SQLite server ── serves dashboard + REST API
                          │
              ┌───────────┴───────────┐
         Flutter web               Flutter Android
```
The ESP8266 has a single 2.4 GHz radio, so it **time‑slices**: join the inverter's
AP to read, then join your home Wi‑Fi to push. It heartbeats even when the
inverter is asleep, so the dashboard can tell "no sun" apart from "scraper down".

## Repo layout
```
esp/       MicroPython firmware (boot.py, main.py, config.py, net.py, inverter.py, store.py, send.py)
server/    FastAPI app (routers, aggregate, db, security) + Dockerfile
app/       Flutter dashboard (web + Android, one codebase)
scripts/   build/deploy helpers
docs/      PLAN, API, UI, PROTOCOL, DEPLOY
```

## Quick start

### 1. Server
```bash
cp .env.example .env          # fill INGEST_TOKEN, JWT_SECRET, ADMIN_PASSWORD
docker compose up -d --build  # dashboard + API on http://<host>:8000
curl -s localhost:8000/healthz
```
The Flutter web build is served by the server at `/` (see `scripts/build_app.sh`).
Configure the app's server URL at build time with `--dart-define=HELIO_SERVER=http://<host>:8081`.

### 2. ESP firmware
```bash
cp esp/config.example.py esp/config.py   # set SSIDs, SERVER_BASE, INGEST_TOKEN
python3 scripts/set_net_wifi.py          # hidden prompt -> esp/wificreds.py (private)
bash scripts/deploy_esp.sh               # flash modules to the connected ESP8266
```

### 3. Android
```bash
bash scripts/deploy_android.sh --build   # build APK + install to a connected device
```

## Configuration
| Where | File | Notes |
|---|---|---|
| Server | `.env` (from `.env.example`) | secrets; gitignored |
| ESP | `esp/config.py` (from `esp/config.example.py`) | endpoints + token; gitignored |
| ESP Wi‑Fi | `esp/wificreds.py` | entered privately, never logged; gitignored |
| App | `--dart-define=HELIO_SERVER=…` + in‑app Settings | server base URL |

`INGEST_TOKEN` must match between the server `.env` and `esp/config.py`.

## Development
```bash
# server
cd server && python -m venv .venv && . .venv/bin/activate && pip install -r requirements.txt
pytest
# esp logic (pure-python parts)
python -m pytest esp/test_esp.py
# app
cd app && flutter pub get && flutter analyze && flutter test
```

## Documentation
- [`docs/PLAN.md`](docs/PLAN.md) — architecture & decisions
- [`docs/API.md`](docs/API.md) — REST contract
- [`docs/UI.md`](docs/UI.md) — design system & screens
- [`docs/PROTOCOL.md`](docs/PROTOCOL.md) — the `home.cgi` reverse‑engineering notes
- [`docs/DEPLOY.md`](docs/DEPLOY.md) — deployment guide

## Security
- Secrets live only in gitignored files (`.env`, `esp/config.py`, `esp/wificreds.py`).
- The dashboard reads the inverter only — it never calls the logger's control
  endpoint (`inv_ctrl.cgi`), which can turn the inverter on/off.
- For public exposure, put the server behind a reverse proxy with authentication
  (e.g. Cloudflare Access) — see `docs/DEPLOY.md`.

## License
MIT — see [LICENSE](LICENSE).
