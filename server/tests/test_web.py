import os
import pathlib

# static dir must contain a built app for these to pass; skip otherwise.
STATIC = pathlib.Path(__file__).resolve().parents[1] / "static"


def test_root_serves_app(client):
    if not (STATIC / "index.html").is_file():
        import pytest
        pytest.skip("web not built")
    r = client.get("/")
    assert r.status_code == 200
    assert "text/html" in r.headers["content-type"]


def test_deeplink_falls_back_to_index(client):
    if not (STATIC / "index.html").is_file():
        import pytest
        pytest.skip("web not built")
    r = client.get("/today")  # SPA path -> index.html, not 404
    assert r.status_code == 200
    assert "<html" in r.text.lower()


def test_api_not_shadowed_by_spa(client):
    assert client.get("/api/v1/status").status_code == 401  # auth, not index.html
