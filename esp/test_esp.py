import os
import sys

sys.path.insert(0, os.path.dirname(__file__))

import inverter  # noqa: E402
import send  # noqa: E402
import store  # noqa: E402

FIXTURE = "\n".join(
    [
        "1", "1", "EAB000000000", "XXXXXXXXXXXXXXXX", "M11",
        "16B21-663R+16B21-658R", "13:51 30/11/2026", "Error", "1",
        "SX00000000000000", "74", "0.40", "OK", "Error",
    ]
)


def test_parse_live_fixture():
    p = inverter.parse(FIXTURE)
    assert p["logger_id"] == "EAB000000000"
    assert p["sn"] == "SX00000000000000"
    assert p["watts"] == 74
    assert p["today_kwh"] == 0.40
    assert p["inverter_ok"] is True
    assert p["cloud_ok"] is False
    assert p["logger_time"] == "13:51 30/11/2026"


def test_parse_short_body_no_crash():
    p = inverter.parse("1\n1\nID\nK\nM11")
    assert p["watts"] is None
    assert p["inverter_ok"] is False


def test_fix_kwh_quirk():
    assert inverter.fix_kwh("0.4") == 0.04
    assert inverter.fix_kwh("0.40") == 0.40
    assert inverter.fix_kwh("42.10") == 42.10
    assert inverter.fix_kwh("7") == 7.0
    assert inverter.fix_kwh("") == 0.0


def test_store_ring(tmp_path):
    p = str(tmp_path / "b.jsonl")
    assert store.enqueue(p, {"a": 1}, 5) == 1
    assert store.enqueue(p, {"a": 2}, 5) == 2
    assert store.peek(p) == [{"a": 1}, {"a": 2}]
    assert store.discard(p, 1) == 1
    assert store.peek(p) == [{"a": 2}]


def test_store_max_evicts_oldest(tmp_path):
    p = str(tmp_path / "b.jsonl")
    for i in range(5):
        store.enqueue(p, {"i": i}, 3)
    assert store.peek(p) == [{"i": 2}, {"i": 3}, {"i": 4}]


def test_split_url():
    assert send.split_url("http://helio.local:8000/api/v1/ingest") == ("helio.local", 8000, "/api/v1/ingest")
    assert send.split_url("http://host/path") == ("host", 80, "/path")
    assert send.split_url("https://host") == ("host", 80, "/")
