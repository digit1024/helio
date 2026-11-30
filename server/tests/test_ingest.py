BODY = {"sn": "S1", "watts": 500, "today_kwh": 1.25, "inverter_ok": True, "logger_id": "L1"}


def test_ingest_requires_token(client):
    assert client.post("/api/v1/ingest", json=BODY).status_code == 401


def test_ingest_bad_token(client):
    r = client.post("/api/v1/ingest", json=BODY, headers={"X-Ingest-Token": "wrong"})
    assert r.status_code == 401
    assert r.json()["error"]["code"] == "unauthorized"


def test_ingest_ok_and_dedupe(client):
    h = {"X-Ingest-Token": "test-token"}
    b = dict(BODY, logger_time="12:00 15/06/2026")
    r = client.post("/api/v1/ingest", json=b, headers=h)
    assert r.status_code == 200, r.text
    assert r.json()["duplicate"] is False
    r2 = client.post("/api/v1/ingest", json=b, headers=h)
    assert r2.json()["duplicate"] is True


def test_ingest_validation(client):
    r = client.post("/api/v1/ingest", json={"watts": 1}, headers={"X-Ingest-Token": "test-token"})
    assert r.status_code == 422
