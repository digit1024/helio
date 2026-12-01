# Helio — Architecture & Design

## 1. Goal
An autonomous ESP8266 reads live production from a Zeversolar Evershine inverter
over the inverter's own Wi‑Fi logger, then publishes samples to **Helio**, a
self‑hosted dashboard. The web dashboard and the Android app share one Flutter
codebase and one FastAPI REST API.

## 2. Key decisions
| Topic | Decision |
|---|---|
| Look | Light & airy theme (dark optional), solar‑amber accent |
| Inverter read | Join the logger's AP (e.g. `ZEVERSOLAR-XXXX`) → `GET http://160.190.0.1/home.cgi` (HTTP/1.1) |
| Polling | Fixed interval, 24/7 (default 300 s; night backoff when the inverter AP is absent) |
| Backend | FastAPI (Python) + SQLite |
| Frontend | Flutter — same codebase → web dashboard + Android |
| Auth | ESP: static `X-Ingest-Token`. App/web: **JWT bearer** (one login → token used by web + Android) |
| Resilience | ESP buffers unsent readings to flash and resends; heartbeat even at night; watchdog reset |
| Day grouping | by **inverter‑reported date** (`logger_date`), server‑date fallback if drifted >2 days |

## 3. Why local read
Zeversolar's ZeverCloud service was discontinued; the legacy ZeverCom logger has
**no user‑editable server field** (verified) and speaks the old protocol, so it
cannot be repointed to the successor platform. Helio therefore reads the logger's
local `home.cgi` endpoint directly. See [`PROTOCOL.md`](PROTOCOL.md) for the field
map and the `fix_kwh` decimal quirk.

## 4. Network model
- **Inverter logger AP** — `ZEVERSOLAR-XXXX` (vendor default password `zeversolar`),
  gateway `160.190.0.1`. The ESP joins this to **read**.
- **Home Wi‑Fi (2.4 GHz)** — the ESP joins this to **send** to the server.

The ESP8266 has a single 2.4 GHz radio. If the logger and the server live on
different, non‑routing networks, the radio must **time‑slice**:
join AP → read → join home Wi‑Fi → POST → sleep. (If your router routes between
them, the ESP can stay on one network and skip the switching.)

## 5. Repo layout
```
esp/      MicroPython: boot.py main.py config.py net.py inverter.py store.py send.py
server/   FastAPI: app/{config,db,security,deps,models,aggregate,main}.py, routers/, tests/, Dockerfile
app/      Flutter — web dashboard + Android (one codebase)
scripts/  build_app.sh, deploy_server.sh, deploy_esp.sh, deploy_android.sh, gen_env.py, set_net_wifi.py
docs/     PLAN, API, UI, PROTOCOL, DEPLOY
```

## 6. Data model (SQLite)
- `readings(id, received_at, ldate, lhhmm, ltime_raw, inverter_sn, logger_id,
  power_w, energy_today_kwh, inverter_online, UNIQUE(inverter_sn, ltime_raw))`
- `scrapers(scraper_id PK, label, sn, first_seen, last_seen_at, last_inverter_online,
  last_watts, last_energy, last_logger_time, last_rssi, last_heap, last_uptime,
  last_restarts, last_reason)`
Full schema + aggregation semantics in [`API.md`](API.md).

## 7. REST API
`/api/v1`: `POST /ingest`, `POST /scraper/heartbeat`, `POST /login`, and
`GET /me /status /overview/today /day /month /year /summary /series /readings /scrapers /export.csv`
+ `GET /healthz`. See [`API.md`](API.md).

## 8. ESP firmware
Loop every `POLL_SEC`:
1. connect the inverter AP → fetch/parse `home.cgi` (apply `fix_kwh`) → enqueue.
2. connect home Wi‑Fi → NTP → drain the buffer, POST each reading with `X-Ingest-Token`,
   then always send a **heartbeat** (so the dashboard can tell "asleep" from "down").
3. disconnect, sleep (`NIGHT_SEC` when the AP is absent, else `POLL_SEC`).
`store.py` is a JSON‑lines ring buffer (cap ~2000, evict oldest) written **atomically**
(temp file + rename), so a reboot or power cut mid‑write can never corrupt the queue —
undelivered samples survive restarts (verified on‑device). try/except around
everything; `machine.reset` after N consecutive hard failures. Reads are HTTP only
(LAN trust — no TLS on the 8266).

## 9. Frontend (Flutter)
One codebase → **web** (`flutter build web`, served by FastAPI at `/`) + **android**.
Riverpod state, `dio` client, `fl_chart`, `go_router` (responsive shell), Material icons.
JWT bearer stored client‑side (localStorage on web, secure storage on Android).
Auto‑refresh is adaptive (fast by day, slow at night) and refreshes **in place**
(invalidate, keeping previous data) so the gauge/numbers don't re‑animate from zero.

## 10. Deployment
See [`DEPLOY.md`](DEPLOY.md). Summary: server runs as one Docker container
(FastAPI + SQLite + built web app); deploy via SSH + `docker compose up -d --build`;
expose publicly behind a reverse proxy with authentication (e.g. Cloudflare Access).

## 11. Security
- Secrets live only in gitignored files: `.env`, `esp/config.py`, `esp/wificreds.py`,
  `android/key.properties`. The inverter Wi‑Fi password is entered via a hidden prompt
  and stored only on the ESP.
- Admin password hashed with PBKDF2‑SHA256 (stdlib); JWT HS256; ingest token compared
  in constant time.
- The project only **reads** the logger; it never calls the control endpoint
  (`inv_ctrl.cgi`) that can switch the inverter on/off.

## 12. Testing / CI
- Server: `pytest` + `ruff`.
- ESP: pure‑Python logic tests (`esp/test_esp.py`) + syntax compile check.
- App: `flutter analyze`, `flutter test`, `flutter build web`.
- Security: secret scanning (gitleaks) + dependency audit.
See `.github/workflows/`.
