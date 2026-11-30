def test_login_ok(client):
    r = client.post("/api/v1/login", json={"username": "admin", "password": "test-admin-pass"})
    assert r.status_code == 200
    assert r.json()["token_type"] == "bearer"


def test_login_bad(client):
    assert client.post("/api/v1/login", json={"username": "admin", "password": "nope"}).status_code == 401


def test_protected_requires_auth(client):
    assert client.get("/api/v1/status").status_code == 401
    assert client.get("/api/v1/overview/today").status_code == 401


def test_me(client, auth):
    r = client.get("/api/v1/me", headers=auth)
    assert r.status_code == 200
    assert r.json()["username"] == "admin"
