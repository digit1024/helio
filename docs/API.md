# Helio API (`/api/v1`) — implemented

Base: `http://<laptop>:8000`. All timestamps **ISO‑8601 UTC** (`YYYY-MM-DDTHH:MM:SS`).
Energy in **kWh**, power in **W**.

## Auth
- **Ingest** (ESP → server): header `X-Ingest-Token: <INGEST_TOKEN>`.
- **App reads**: header `Authorization: Bearer <JWT>` from `POST /login`. JWT `HS256`,
  TTL `JWT_TTL_SECONDS` (default 7 d). No cookie session.
- Errors use envelope `{"error":{"code","message","details":{}}}` with proper HTTP status
  (401 unauthorized, 404 not found, 422 validation).

## Endpoints

### `GET /healthz`  (no auth)
`{"ok":true,"version":"1.0.0"}`

### `POST /api/v1/login`
```json
{ "username": "admin", "password": "..." }
```
→ `200`
```json
{ "access_token": "<jwt>", "token_type": "bearer", "expires_in": 604800,
  "user": { "username": "admin" } }
```

### `POST /api/v1/ingest`  *(X‑Ingest‑Token)*
```json
{ "sn": "SX00000000000000", "logger_id": "EAB000000000",
  "watts": 1340, "today_kwh": 3.27, "inverter_ok": true,
  "logger_time": "13:55 30/11/2026" }
```
Server derives `ldate` from `logger_time` (DD/MM/YYYY); drift >2 d → server date.
Dedup on `(sn, logger_time)`.
→ `200` `{"ok":true,"received_at":"2026-11-30T13:55:39","duplicate":false}` (or `duplicate:true`)

### `GET /api/v1/me` *(JWT)*  → `{"username":"admin"}`

### `GET /api/v1/status` *(JWT)* — header badge / liveness
```json
{ "server_time":"2026-11-30T13:55:39","version":"1.0.0","inverter_online":true,
  "last_reading_at":"2026-11-30T13:55:39","seconds_since_last":0,"stale":false,
  "capacity_w":8000,"logger_id":"EAB000000000","sn":"SX00000000000000",
  "samples_today":1,"date":"2026-11-30" }
```
`stale = seconds_since_last > POLL_SEC × STALE_FACTOR`. UI pill: Live / Stale / Night(!inverter_online) / Offline(stale).

### `GET /api/v1/overview/today` *(JWT)* — Today hero
```json
{ "date":"2026-11-30","power_w":1340,"capacity_w":8000,"online":true,
  "updated_at":"2026-11-30T13:55:39","energy_today_kwh":3.27,"peak_power_w":1340,
  "peak_at":"2026-11-30T13:55:39","uptime_pct":100,
  "hourly":[{"h":0,"power_w":0}, ...24...],
  "yesterday_kwh":0.0,"impact":{"co2_kg":1.31,"km_ev":16.3,"trees_per_year":0.06} }
```

### `GET /api/v1/day?date=YYYY-MM-DD` *(JWT)* — intraday curve
```json
{ "date":"...","energy_kwh":6.4,"peak_power_w":2200,"online_fraction":0.86,
  "series":[{"t":"13:00","power_w":2200}, ...], "hourly":[ ...24... ] }
```

### `GET /api/v1/month?month=YYYY-MM` *(JWT)* — daily bars
```json
{ "month":"2026-11","energy_kwh":118.4,"avg_daily_kwh":3.95,
  "best_day":{"date":"2026-11-18","energy_kwh":9.8},"prev_month_kwh":243.1,
  "days":[{"date":"2026-11-01","energy_kwh":2.1,"peak_power_w":1500,"online":0.9}, ...] }
```

### `GET /api/v1/year?year=YYYY` *(JWT)* — monthly bars
```json
{ "year":2026,"energy_kwh":5800,"prev_year_kwh":6120,
  "best_month":{"month":"2026-06","energy_kwh":912},
  "months":[{"month":"2026-01","energy_kwh":120}, ...] }
```

### `GET /api/v1/summary` *(JWT)* — lifetime + streaks + impact
```json
{ "first_reading":"2023-04-12","last_reading":"2026-11-30","lifetime_kwh":14820,
  "total_days":430,"avg_daily_kwh":34.5,"best_day":{"date":"2024-06-21","energy_kwh":41.2},
  "current_streak_days":5,"longest_streak_days":46,"impact":{"co2_kg":5928,"km_ev":29640,"trees_per_year":282.3},
  "by_year":[{"year":2023,"energy_kwh":4300}, ...] }
```

### `GET /api/v1/series?start=YYYY-MM-DD&end=YYYY-MM-DD&bucket=min15|hr1|day1` *(JWT)*
`[{"t":"2026-11-30T13:00","power_w":1340}, ...]`

### `GET /api/v1/readings?date=&limit=&offset=` *(JWT)* — raw table
`{"total":N,"items":[{row}, ...]}`

### `GET /api/v1/export.csv?year=YYYY` *(JWT)* — CSV download (`text/csv`)

## Aggregation semantics
- daily energy = `MAX(energy_today_kwh)` per `ldate` (E_Today resets at midnight).
- month energy = Σ daily; year = Σ month; lifetime = Σ daily. `avg_daily` = total ÷ days.
- peak = `MAX(power_w)`; uptime = `AVG(inverter_online)`; hourly = `MAX(power_w)` per hour.
- streaks = consecutive `ldate` with daily energy > 0 (current ends at latest, longest overall).
- impact: `co2 = kWh × GRID_CO2_KG_PER_KWH`; `km_ev = kWh ÷ EV_KWH_PER_KM`; `trees = co2 ÷ TREE_CO2_KG_PER_YEAR`. **Estimates.**

## Config (env, see `.env.example`)
`SQLITE_PATH, INGEST_TOKEN, JWT_SECRET, JWT_TTL_SECONDS, ADMIN_USER, ADMIN_PASSWORD[_HASH],
POLL_SEC, STALE_FACTOR, RATED_CAPACITY_W, GRID_CO2_KG_PER_KWH, EV_KWH_PER_KM, TREE_CO2_KG_PER_YEAR, STATIC_DIR`.
