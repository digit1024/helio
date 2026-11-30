from conftest import seed

D = "2026-06-15"
HRS = [6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19]
WAT = [0, 0, 100, 400, 900, 1500, 2000, 2200, 2000, 1500, 900, 400, 100, 0]
ENG = [0.0, 0.0, 0.1, 0.3, 0.8, 1.5, 2.4, 3.4, 4.4, 5.2, 5.9, 6.2, 6.35, 6.4]

DAY = [(D, f"{h:02d}:00", WAT[i], ENG[i], 1, f"{D}T{h:02d}:00:00") for i, h in enumerate(HRS)]
OTHER = [
    ("2026-06-14", "12:00", 1800, 5.0, 1, "2026-06-14T12:00:00"),
    ("2026-05-20", "12:00", 1600, 7.0, 1, "2026-05-20T12:00:00"),
    ("2025-06-10", "12:00", 2000, 8.0, 1, "2025-06-10T12:00:00"),
]


def test_overview(client, auth):
    seed("S1", DAY + OTHER)
    o = client.get("/api/v1/overview/today", headers=auth).json()
    assert o["date"] == D
    assert o["energy_today_kwh"] == 6.4
    assert o["peak_power_w"] == 2200
    assert o["yesterday_kwh"] == 5.0
    assert o["capacity_w"] == 8000
    assert o["uptime_pct"] == 100
    assert o["hourly"][13]["power_w"] == 2200
    assert o["impact"]["co2_kg"] == round(6.4 * 0.4, 2)


def test_day(client, auth):
    seed("S1", DAY + OTHER)
    d = client.get(f"/api/v1/day?date={D}", headers=auth).json()
    assert d["energy_kwh"] == 6.4
    assert d["peak_power_w"] == 2200
    assert len(d["series"]) == len(HRS)


def test_month(client, auth):
    seed("S1", DAY + OTHER)
    m = client.get("/api/v1/month?month=2026-06", headers=auth).json()
    assert m["energy_kwh"] == round(6.4 + 5.0, 2)
    assert m["best_day"]["date"] == D
    assert m["prev_month_kwh"] == 7.0
    assert len(m["days"]) == 2


def test_year(client, auth):
    seed("S1", DAY + OTHER)
    y = client.get("/api/v1/year?year=2026", headers=auth).json()
    assert y["energy_kwh"] == round(6.4 + 5.0 + 7.0, 2)
    assert y["best_month"]["month"] == "2026-06"
    assert y["prev_year_kwh"] == 8.0


def test_summary_and_streaks(client, auth):
    seed("S1", DAY + OTHER)
    s = client.get("/api/v1/summary", headers=auth).json()
    assert s["lifetime_kwh"] == round(6.4 + 5.0 + 7.0 + 8.0, 2)
    assert s["total_days"] == 4
    assert s["best_day"] == {"date": "2025-06-10", "energy_kwh": 8.0}
    assert s["current_streak_days"] == 2
    assert s["longest_streak_days"] == 2
    assert s["by_year"] == [{"year": 2025, "energy_kwh": 8.0}, {"year": 2026, "energy_kwh": 18.4}]


def test_series_and_csv(client, auth):
    seed("S1", DAY + OTHER)
    ser = client.get(f"/api/v1/series?start={D}&end={D}&bucket=hr1", headers=auth).json()
    assert any(p["power_w"] == 2200 for p in ser)
    r = client.get("/api/v1/export.csv?year=2026", headers=auth)
    assert r.status_code == 200
    assert r.headers["content-type"].startswith("text/csv")
    assert "2026-06-15" in r.text
