H = {"X-Ingest-Token": "test-token"}


def _hb(client, **kw):
    base = {"scraper_id": "ESPscrapper", "inverter_online": False, "reason": "asleep",
            "rssi": -55, "free_heap": 42000, "uptime_s": 120, "restarts": 0, "cause": "PWRON_RESET"}
    base.update(kw)
    return client.post("/api/v1/scraper/heartbeat", json=base, headers=H)


def test_heartbeat_requires_token(client):
    assert client.post("/api/v1/scraper/heartbeat", json={"scraper_id": "x", "inverter_online": True}).status_code == 401


def test_status_offline_without_heartbeat(client, auth):
    s = client.get("/api/v1/status", headers=auth).json()
    assert s["scraper_online"] is False
    assert s["state"] == "Offline"


def test_night_state(client, auth):
    assert _hb(client).status_code == 200
    s = client.get("/api/v1/status", headers=auth).json()
    assert s["scraper_online"] is True
    assert s["state"] == "Night"
    assert s["inverter_online"] is False


def test_live_state_and_scrapers(client, auth):
    _hb(client, inverter_online=True, reason=None, watts=1200, today_kwh=3.4, sn="SX1")
    s = client.get("/api/v1/status", headers=auth).json()
    assert s["state"] == "Live"
    assert s["sn"] == "SX1"
    items = client.get("/api/v1/scrapers", headers=auth).json()["items"]
    assert items[0]["scraper_id"] == "ESPscrapper"
    assert items[0]["rssi"] == -55 and items[0]["online"] is True
    assert items[0]["cause"] == "PWRON_RESET"


def test_degraded_state(client, auth):
    _hb(client, inverter_online=False, reason="error")
    s = client.get("/api/v1/status", headers=auth).json()
    assert s["state"] == "Degraded"
