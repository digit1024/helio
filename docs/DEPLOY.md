# Helio — Deployment Guide

Generic, provider‑agnostic deployment. Replace the example hostnames/IPs with your own.

## Components
- **Server**: single Docker image (`server/`) that runs FastAPI, the SQLite DB, and the
  built Flutter web app (mounted at `/`). Publish on a LAN port (default `8000`).
- **ESP**: MicroPython firmware pushed over USB serial (no build step).
- **App**: the same Flutter code builds to web (served by the server) and Android APK.

## 1. Server
```bash
cp .env.example .env      # set INGEST_TOKEN, JWT_SECRET, ADMIN_PASSWORD (strong values)
docker compose up -d --build
curl -s http://<server-host>:8000/healthz
```
- Data persists in `./data` (SQLite). Bind‑mount it to a stable path.
- `SERVER_PORT` controls the published host port (default `8000`).

## 2. Build + serve the web app from the server
```bash
bash scripts/build_app.sh          # flutter build web -> server/static/
bash scripts/deploy_server.sh      # rsync code + docker compose up -d --build + healthcheck
```
`deploy_server.sh` targets `user@host:~/helio` via SSH (override with `HELIO_HOST`,
`HELIO_REMOTE`, `SERVER_PORT`). It syncs `server/` (including `static/`) and rebuilds
on the host — no image registry needed.

## 3. Public / remote access (recommended: reverse proxy + auth)
Expose the server through a reverse proxy with an authentication layer, e.g.
**Cloudflare Tunnel + Access**:
1. Point a tunnel/hostname at `http://<server-host>:<port>`.
2. Enable Access (email allowlist / OTP) on that hostname.
3. The Flutter app uses the same REST API over that URL — set it in **Settings → Base URL**
   (or `--dart-define=HELIO_SERVER=https://your-hostname`).

Because the app is JWT‑protected, Access is defense‑in‑depth for the login page itself.

## 4. Cache headers
The server sends:
- `Cache-Control: no-store` for HTML and API responses
- `no-cache, must-revalidate` for JS
- `public, max-age=3600` for hashed assets under `/assets` and `/canvaskit`

This keeps a CDN/edge (e.g. Cloudflare) from serving a stale build. After a deploy,
purge the CDN once if it cached the previous assets.

## 5. ESP
```bash
cp esp/config.example.py esp/config.py   # SSIDs, SERVER_BASE, INGEST_TOKEN (match server)
python3 scripts/set_net_wifi.py          # hidden prompt -> esp/wificreds.py (private)
bash scripts/deploy_esp.sh               # push modules to the connected ESP8266
sg dialout -c 'mpremote connect /dev/ttyUSB0 reset'   # start the loop (or repl to watch)
```
- The ESP must be in range of **both** the inverter AP and your home 2.4 GHz Wi‑Fi.
- `INGEST_TOKEN` in `esp/config.py` must equal the server's `.env`.

## 6. Android
```bash
bash scripts/deploy_android.sh --build   # flutter build apk --release + adb install + launch
```
For Play Store, generate an upload keystore and reference it from
`android/key.properties` (gitignored).

## Secrets checklist
- Never commit `.env`, `esp/config.py`, `esp/wificreds.py`, `android/key.properties`
  (all gitignored).
- Rotate `INGEST_TOKEN` / `JWT_SECRET` / `ADMIN_PASSWORD` if exposed.
- The inverter Wi‑Fi password is entered via a hidden prompt and stored only on the ESP.
