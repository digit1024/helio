import os
import pathlib
import sys

import pytest

SERVER = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(SERVER))

os.environ["SQLITE_PATH"] = str(SERVER / "data" / "test.db")
os.environ["STATIC_DIR"] = str(SERVER / "static")
os.environ["INGEST_TOKEN"] = "test-token"
os.environ["JWT_SECRET"] = "test-secret"
os.environ["ADMIN_USER"] = "admin"
os.environ["ADMIN_PASSWORD"] = "test-admin-pass"
os.environ["POLL_SEC"] = "300"

from app.config import get_settings  # noqa: E402
from app.db import get_conn, init_db  # noqa: E402

get_settings.cache_clear()

from fastapi.testclient import TestClient  # noqa: E402
from app.main import app  # noqa: E402


@pytest.fixture
def client():
    p = pathlib.Path(os.environ["SQLITE_PATH"])
    if p.exists():
        p.unlink()
    init_db()
    with TestClient(app) as c:
        yield c


@pytest.fixture
def auth(client):
    r = client.post("/api/v1/login", json={"username": "admin", "password": "test-admin-pass"})
    assert r.status_code == 200, r.text
    return {"Authorization": "Bearer " + r.json()["access_token"]}


def seed(sn, rows):
    """rows: list of (ldate, lhhmm, power_w, energy_today, online, received_at)."""
    from app.aggregate import insert_row

    conn = get_conn()
    try:
        for ldate, lhhmm, watts, energy, online, recv in rows:
            insert_row(conn, sn=sn, watts=watts, energy=energy, online=online,
                       ldate=ldate, lhhmm=lhhmm, received_at=recv)
    finally:
        conn.close()
