from datetime import datetime, timedelta, timezone

from .config import Settings

DOW_TOL = 2  # days


def now_utc() -> datetime:
    return datetime.now(timezone.utc)


def iso(dt: datetime) -> str:
    return dt.astimezone(timezone.utc).strftime("%Y-%m-%dT%H:%M:%S")


def _date_str(d) -> str:
    return d.strftime("%Y-%m-%d")


def parse_logger_time(ltime_raw, now: datetime, tol_days: int = DOW_TOL):
    """Parse 'HH:MM DD/MM/YYYY' -> (ldate ISO, lhhmm). Fallback ldate to server date
    if unparseable or grossly drifted (e.g. ESP/logger RTC reset)."""
    server_date = _date_str(now)
    if not ltime_raw:
        return server_date, None
    try:
        hhmm, datep = ltime_raw.strip().split()
        h, m = (int(x) for x in hhmm.split(":"))
        d, mo, y = (int(x) for x in datep.split("/"))
        if y < 100:
            y += 2000
        parsed = datetime(y, mo, d, h % 24, m % 60, tzinfo=timezone.utc)
        lhhmm = f"{h:02d}:{m:02d}"
        if abs((parsed - now).days) > tol_days:
            return server_date, lhhmm
        return _date_str(parsed), lhhmm
    except Exception:
        return server_date, None


def insert_row(conn, *, sn, watts, energy, online, ldate, lhhmm=None, ltime_raw=None,
               logger_id=None, received_at=None):
    received_at = received_at or iso(now_utc())
    if ltime_raw is None and lhhmm:
        ltime_raw = f"{lhhmm} {_to_dmy(ldate)}"
    cur = conn.execute(
        "INSERT OR IGNORE INTO readings (received_at, ldate, lhhmm, ltime_raw, inverter_sn,"
        " logger_id, power_w, energy_today_kwh, inverter_online) VALUES (?,?,?,?,?,?,?,?,?)",
        (received_at, ldate, lhhmm, ltime_raw, sn, logger_id, watts, energy, 1 if online else 0),
    )
    conn.commit()
    return "created" if cur.rowcount else "duplicate"


def _to_dmy(iso_date):
    if not iso_date:
        return ""
    y, m, d = iso_date.split("-")
    return f"{d}/{m}/{y}"


def ingest_reading(conn, data, settings: Settings, now=None):
    now = now or now_utc()
    ldate, lhhmm = parse_logger_time(data.logger_time, now)
    ltime_raw = data.logger_time
    received_at = iso(now)
    status = insert_row(
        conn, sn=data.sn, watts=data.watts, energy=data.today_kwh, online=data.inverter_ok,
        ldate=ldate, lhhmm=lhhmm, ltime_raw=ltime_raw, logger_id=data.logger_id,
        received_at=received_at,
    )
    return {"status": status, "received_at": received_at, "ldate": ldate}


def _latest_date(conn):
    row = conn.execute("SELECT MAX(ldate) d FROM readings WHERE ldate IS NOT NULL").fetchone()
    return row["d"] if row and row["d"] else _date_str(now_utc())


def _day_stats(conn, ldate):
    r = conn.execute(
        "SELECT MAX(power_w) peak, MAX(energy_today_kwh) energy, AVG(inverter_online) online, COUNT(*) n"
        " FROM readings WHERE ldate = ?",
        (ldate,),
    ).fetchone()
    return {
        "date": ldate,
        "energy": round(r["energy"], 2) if r["energy"] is not None else 0.0,
        "peak": int(r["peak"]) if r["peak"] is not None else 0,
        "online": round(r["online"], 3) if r["online"] is not None else 0.0,
        "n": r["n"],
    }


def _hourly(conn, ldate):
    rows = conn.execute(
        "SELECT lhhmm h, MAX(power_w) p FROM readings WHERE ldate=? AND lhhmm IS NOT NULL"
        " GROUP BY substr(lhhmm,1,2)",
        (ldate,),
    ).fetchall()
    by_h = {int(r["h"][:2]): int(r["p"] or 0) for r in rows}
    return [{"h": h, "power_w": by_h.get(h, 0)} for h in range(24)]


def _impact(energy_kwh, settings: Settings):
    co2 = energy_kwh * settings.grid_co2_kg_per_kwh
    return {
        "co2_kg": round(co2, 2),
        "km_ev": round(energy_kwh / settings.ev_kwh_per_km, 1),
        "trees_per_year": round(co2 / settings.tree_co2_kg_per_year, 2),
    }


def heartbeat(conn, data, settings, now=None):
    now = now or now_utc()
    seen = iso(now)
    row = conn.execute("SELECT first_seen FROM scrapers WHERE scraper_id=?", (data.scraper_id,)).fetchone()
    first = row["first_seen"] if row else seen
    conn.execute(
        "INSERT INTO scrapers (scraper_id, label, sn, first_seen, last_seen_at, last_inverter_online,"
        " last_watts, last_energy, last_logger_time, last_rssi, last_heap, last_uptime, last_restarts, last_reason, last_cause)"
        " VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)"
        " ON CONFLICT(scraper_id) DO UPDATE SET label=excluded.label, sn=excluded.sn, last_seen_at=excluded.last_seen_at,"
        " last_inverter_online=excluded.last_inverter_online, last_watts=excluded.last_watts,"
        " last_energy=excluded.last_energy, last_logger_time=excluded.last_logger_time, last_rssi=excluded.last_rssi,"
        " last_heap=excluded.last_heap, last_uptime=excluded.last_uptime, last_restarts=excluded.last_restarts,"
        " last_reason=excluded.last_reason, last_cause=excluded.last_cause",
        (data.scraper_id, data.label, data.sn, first, seen, 1 if data.inverter_online else 0,
         data.watts, data.today_kwh, data.logger_time, data.rssi, data.free_heap, data.uptime_s,
         data.restarts, data.reason, data.cause),
    )
    conn.commit()
    return {"scraper_id": data.scraper_id, "last_seen_at": seen}


def _scraper(conn):
    return conn.execute("SELECT * FROM scrapers ORDER BY last_seen_at DESC LIMIT 1").fetchone()


def get_status(conn, settings: Settings):
    today = _latest_date(conn)
    last = conn.execute("SELECT received_at, inverter_online FROM readings ORDER BY received_at DESC LIMIT 1").fetchone()
    sn = logger_id = None
    if last:
        top = conn.execute("SELECT inverter_sn sn, logger_id lid FROM readings ORDER BY received_at DESC LIMIT 1").fetchone()
        sn, logger_id = top["sn"], top["lid"]
    samples = conn.execute("SELECT COUNT(*) c FROM readings WHERE ldate=?", (today,)).fetchone()["c"]
    now = now_utc()
    secs = None
    online = False
    if last:
        la = datetime.strptime(last["received_at"], "%Y-%m-%dT%H:%M:%S").replace(tzinfo=timezone.utc)
        secs = int((now - la).total_seconds())
        online = bool(last["inverter_online"])

    sc = _scraper(conn)
    scraper_online = False
    hb_secs = None
    state = "Offline"
    if sc and sc["last_seen_at"]:
        hs = datetime.strptime(sc["last_seen_at"], "%Y-%m-%dT%H:%M:%S").replace(tzinfo=timezone.utc)
        hb_secs = int((now - hs).total_seconds())
        threshold = max(settings.poll_sec, settings.night_sec) * settings.heartbeat_stale_factor
        scraper_online = hb_secs <= threshold
        sn = sn or sc["sn"]
        logger_id = logger_id or sc["label"]
        if not scraper_online:
            state = "Offline"
        elif sc["last_reason"] == "asleep":
            state = "Night"
        elif sc["last_inverter_online"]:
            state = "Live"
        else:
            state = "Degraded"
        online = bool(sc["last_inverter_online"]) if scraper_online else online

    stale = secs is None or secs > settings.poll_sec * settings.stale_factor
    return {
        "server_time": iso(now), "version": settings.version,
        "inverter_online": online, "last_reading_at": last["received_at"] if last else None,
        "seconds_since_last": secs, "stale": stale, "capacity_w": settings.rated_capacity_w,
        "logger_id": logger_id, "sn": sn, "samples_today": samples, "date": today,
        "scraper_online": scraper_online, "seconds_since_heartbeat": hb_secs, "state": state,
    }


def get_today_overview(conn, settings: Settings):
    today = _latest_date(conn)
    st = _day_stats(conn, today)
    yest = _date_str(datetime.strptime(today, "%Y-%m-%d").replace(tzinfo=timezone.utc) - timedelta(days=1))
    ys = _day_stats(conn, yest)
    last = conn.execute("SELECT power_w, received_at FROM readings WHERE ldate=? ORDER BY received_at DESC LIMIT 1",
                        (today,)).fetchone()
    peak_row = conn.execute("SELECT received_at FROM readings WHERE ldate=? ORDER BY power_w DESC LIMIT 1",
                            (today,)).fetchone()
    power = int(last["power_w"]) if last else 0
    online = bool(last["power_w"] and last["power_w"] > 0) if last else bool(st["online"])
    return {
        "date": today, "power_w": power, "capacity_w": settings.rated_capacity_w,
        "online": online, "updated_at": last["received_at"] if last else None,
        "energy_today_kwh": st["energy"], "peak_power_w": st["peak"],
        "peak_at": peak_row["received_at"] if peak_row else None,
        "uptime_pct": round(st["online"] * 100), "hourly": _hourly(conn, today),
        "yesterday_kwh": ys["energy"], "impact": _impact(st["energy"], settings),
    }


def get_day(conn, date):
    st = _day_stats(conn, date)
    series = conn.execute(
        "SELECT lhhmm t, MAX(power_w) p FROM readings WHERE ldate=? AND lhhmm IS NOT NULL GROUP BY lhhmm ORDER BY lhhmm",
        (date,),
    ).fetchall()
    return {
        "date": date, "energy_kwh": st["energy"], "peak_power_w": st["peak"], "peak_at": None,
        "online_fraction": round(st["online"], 3),
        "series": [{"t": s["t"], "power_w": int(s["p"] or 0)} for s in series],
        "hourly": _hourly(conn, date),
    }


def _daily_between(conn, like, param):
    rows = conn.execute(
        "SELECT ldate d, MAX(energy_today_kwh) e, MAX(power_w) p, AVG(inverter_online) o"
        " FROM readings WHERE ldate LIKE ? GROUP BY ldate ORDER BY ldate", (like + "%",),
    ).fetchall()
    return [{"date": r["d"], "energy_kwh": round(r["e"] or 0, 2),
             "peak_power_w": int(r["p"] or 0), "online": round(r["o"] or 0, 3)} for r in rows]


def get_month(conn, settings, month):
    days = _daily_between(conn, month, month)
    total = round(sum(d["energy_kwh"] for d in days), 2)
    best = max(days, key=lambda d: d["energy_kwh"], default=None)
    prev_date = (datetime.strptime(month + "-01", "%Y-%m-%d") - timedelta(days=1)).strftime("%Y-%m")
    prev_days = _daily_between(conn, prev_date, prev_date)
    return {
        "month": month, "energy_kwh": total,
        "avg_daily_kwh": round(total / len(days), 2) if days else 0.0,
        "best_day": ({"date": best["date"], "energy_kwh": best["energy_kwh"]} if best else None),
        "prev_month_kwh": round(sum(d["energy_kwh"] for d in prev_days), 2),
        "days": days,
    }


def get_year(conn, settings, year):
    days = _daily_between(conn, str(year), year)
    by_month = {}
    for d in days:
        m = d["date"][:7]
        e = by_month.setdefault(m, {"month": m, "energy_kwh": 0.0, "peak_power_w": 0})
        e["energy_kwh"] = round(e["energy_kwh"] + d["energy_kwh"], 2)
        e["peak_power_w"] = max(e["peak_power_w"], d["peak_power_w"])
    months = [by_month[k] for k in sorted(by_month)]
    total = round(sum(m["energy_kwh"] for m in months), 2)
    best = max(months, key=lambda m: m["energy_kwh"], default=None)
    prev_year = str(int(year) - 1)
    pdays = _daily_between(conn, prev_year, prev_year)
    return {
        "year": int(year), "energy_kwh": total, "prev_year_kwh": round(sum(d["energy_kwh"] for d in pdays), 2),
        "best_month": ({"month": best["month"], "energy_kwh": best["energy_kwh"]} if best else None),
        "months": months,
    }


def _streaks(dates_with_energy):
    ds = sorted(set(dates_with_energy))
    if not ds:
        return {"current_streak_days": 0, "longest_streak_days": 0}
    dd = {datetime.strptime(x, "%Y-%m-%d").date() for x in ds}
    last = max(dd)
    cur = 0
    probe = last
    while probe in dd:
        cur += 1
        probe -= timedelta(days=1)
    longest = 0
    run = 0
    prev = None
    for d in sorted(dd):
        run = run + 1 if prev and (d - prev).days == 1 else 1
        longest = max(longest, run)
        prev = d
    return {"current_streak_days": cur, "longest_streak_days": longest}


def get_summary(conn, settings):
    first = conn.execute("SELECT MIN(ldate) d FROM readings").fetchone()["d"]
    last = conn.execute("SELECT MAX(ldate) d FROM readings").fetchone()["d"]
    days = conn.execute(
        "SELECT ldate d, MAX(energy_today_kwh) e, MAX(power_w) p FROM readings GROUP BY ldate ORDER BY ldate"
    ).fetchall()
    day_rows = [{"date": r["d"], "energy_kwh": round(r["e"] or 0, 2)} for r in days]
    lifetime = round(sum(d["energy_kwh"] for d in day_rows), 2)
    best = max(day_rows, key=lambda d: d["energy_kwh"], default=None)
    productive = [d["date"] for d in day_rows if d["energy_kwh"] > 0]
    by_year = {}
    for d in day_rows:
        if not d["date"]:
            continue
        y = d["date"][:4]
        by_year[y] = round(by_year.get(y, 0.0) + d["energy_kwh"], 2)
    return {
        "first_reading": first, "last_reading": last, "lifetime_kwh": lifetime,
        "total_days": len(day_rows), "avg_daily_kwh": round(lifetime / len(day_rows), 2) if day_rows else 0.0,
        "best_day": ({"date": best["date"], "energy_kwh": best["energy_kwh"]} if best else None),
        **_streaks(productive), "impact": _impact(lifetime, settings),
        "by_year": [{"year": int(y), "energy_kwh": by_year[y]} for y in sorted(by_year)],
    }


def get_series(conn, start, end, bucket):
    col = {
        "day1": "ldate",
        "hr1": "substr(received_at,1,13)||':00'",
        "min15": "substr(received_at,1,14)||printf('%02d',(CAST(substr(received_at,15,2) AS INT)/15)*15)",
    }.get(bucket, "ldate")
    where = "WHERE ldate BETWEEN ? AND ?" if bucket == "day1" else "WHERE substr(received_at,1,10) BETWEEN ? AND ?"
    rows = conn.execute(
        f"SELECT {col} t, MAX(power_w) p FROM readings {where} GROUP BY t ORDER BY t",
        (start, end),
    ).fetchall()
    return [{"t": r["t"], "power_w": int(r["p"] or 0)} for r in rows]


def get_readings_page(conn, date, limit, offset):
    rows = conn.execute(
        "SELECT * FROM readings WHERE ldate=? ORDER BY received_at DESC LIMIT ? OFFSET ?",
        (date, limit, offset),
    ).fetchall()
    total = conn.execute("SELECT COUNT(*) c FROM readings WHERE ldate=?", (date,)).fetchone()["c"]
    return {"total": total, "items": [dict(r) for r in rows]}


def get_scrapers(conn, settings: Settings):
    now = now_utc()
    out = []
    for sc in conn.execute("SELECT * FROM scrapers ORDER BY last_seen_at DESC").fetchall():
        secs = None
        online = False
        if sc["last_seen_at"]:
            hs = datetime.strptime(sc["last_seen_at"], "%Y-%m-%dT%H:%M:%S").replace(tzinfo=timezone.utc)
            secs = int((now - hs).total_seconds())
            threshold = max(settings.poll_sec, settings.night_sec) * settings.heartbeat_stale_factor
            online = secs <= threshold
        out.append({
            "scraper_id": sc["scraper_id"], "label": sc["label"], "sn": sc["sn"],
            "first_seen": sc["first_seen"], "last_seen_at": sc["last_seen_at"],
            "online": online, "seconds_since_heartbeat": secs,
            "inverter_online": bool(sc["last_inverter_online"]), "last_watts": sc["last_watts"],
            "last_energy": sc["last_energy"], "rssi": sc["last_rssi"], "free_heap": sc["last_heap"],
            "uptime_s": sc["last_uptime"], "restarts": sc["last_restarts"], "reason": sc["last_reason"],
            "cause": sc["last_cause"],
        })
    return out


def iter_year_csv(conn, year):
    yield ["received_at", "ldate", "lhhmm", "inverter_sn", "power_w", "energy_today_kwh", "inverter_online"]
    rows = conn.execute("SELECT * FROM readings WHERE ldate LIKE ? ORDER BY received_at", (f"{year}%",)).fetchall()
    for r in rows:
        yield [r["received_at"], r["ldate"], r["lhhmm"] or "", r["inverter_sn"], r["power_w"],
               r["energy_today_kwh"], r["inverter_online"]]
