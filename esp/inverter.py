try:
    import socket
except ImportError:
    import usocket as socket
import time


def http_get(host, port, path, timeout=8, retries=3):
    last = None
    for _ in range(retries):
        try:
            return _http_get_once(host, port, path, timeout)
        except OSError as e:
            last = e
            time.sleep(1)
    raise (last or OSError("http_get failed"))


def _http_get_once(host, port, path, timeout):
    s = socket.socket()
    s.settimeout(timeout)
    d = b""
    try:
        s.connect((host, int(port)))
        s.send(("GET %s HTTP/1.1\r\nHost: %s\r\nConnection: close\r\n\r\n" % (path, host)).encode())
        while len(d) < 20000:
            try:
                c = s.recv(256)
            except OSError:
                break
            if not c:
                break
            d += c
    finally:
        s.close()
    if not d:
        raise OSError("empty response")
    i = d.find(b"\r\n\r\n")
    return (d[i + 4:] if i >= 0 else d).decode("utf-8", "replace")


def fix_kwh(s):
    s = (s or "").strip()
    if "." in s:
        parts = s.split(".")
        a = parts[0]
        b = parts[1] if len(parts) > 1 else ""
        if len(b) == 1:
            b = "0" + b
        s = a + "." + b
    try:
        return float(s)
    except ValueError:
        return 0.0


def parse(body):
    L = [x.strip() for x in body.split("\n")]

    def g(i):
        return L[i] if i < len(L) else ""

    try:
        watts = int(float(g(10)))
    except ValueError:
        watts = None
    return {
        "logger_id": g(2),
        "logger_time": g(6),
        "cloud_ok": g(7).startswith("OK"),
        "row": g(8),
        "sn": g(9),
        "watts": watts,
        "today_kwh": fix_kwh(g(11)),
        "inverter_ok": g(12).startswith("OK"),
    }


def read_sample(cfg):
    body = http_get(cfg["INV_HOST"], cfg["INV_PORT"], cfg["INV_PATH"], cfg.get("REQ_TIMEOUT", 8))
    return parse(body)
