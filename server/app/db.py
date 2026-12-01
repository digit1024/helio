import os
import sqlite3

from .config import get_settings

SCHEMA = """
CREATE TABLE IF NOT EXISTS readings (
    id INTEGER PRIMARY KEY,
    received_at TEXT NOT NULL,
    ldate TEXT,
    lhhmm TEXT,
    ltime_raw TEXT,
    inverter_sn TEXT NOT NULL,
    logger_id TEXT,
    power_w INTEGER,
    energy_today_kwh REAL,
    inverter_online INTEGER CHECK (inverter_online IN (0, 1)),
    UNIQUE (inverter_sn, ltime_raw)
);
CREATE INDEX IF NOT EXISTS ix_readings_ldate ON readings (ldate);
CREATE INDEX IF NOT EXISTS ix_readings_recv ON readings (received_at);

CREATE TABLE IF NOT EXISTS scrapers (
    scraper_id TEXT PRIMARY KEY,
    label TEXT,
    sn TEXT,
    first_seen TEXT,
    last_seen_at TEXT,
    last_inverter_online INTEGER,
    last_watts INTEGER,
    last_energy REAL,
    last_logger_time TEXT,
    last_rssi INTEGER,
    last_heap INTEGER,
    last_uptime INTEGER,
    last_restarts INTEGER,
    last_reason TEXT,
    last_cause TEXT
);
"""

MIGRATIONS = [
    "ALTER TABLE scrapers ADD COLUMN last_cause TEXT",
]


def get_conn() -> sqlite3.Connection:
    settings = get_settings()
    os.makedirs(os.path.dirname(settings.sqlite_path) or ".", exist_ok=True)
    conn = sqlite3.connect(settings.sqlite_path)
    conn.row_factory = sqlite3.Row
    conn.execute("PRAGMA foreign_keys = ON")
    return conn


def init_db() -> None:
    conn = get_conn()
    try:
        conn.executescript(SCHEMA)
        for m in MIGRATIONS:
            try:
                conn.execute(m)
            except sqlite3.OperationalError:
                pass  # column already present
        conn.commit()
    finally:
        conn.close()
