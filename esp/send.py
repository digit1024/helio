try:
    import socket
except ImportError:
    import usocket as socket
try:
    import json
except ImportError:
    import ujson as json


def split_url(url):
    if url.startswith("http://"):
        s = url[7:]
    elif url.startswith("https://"):
        s = url[8:]
    else:
        s = url
    if "/" in s:
        host, path = s.split("/", 1)
        path = "/" + path
    else:
        host, path = s, "/"
    if ":" in host:
        h, p = host.split(":", 1)
        return h, int(p), path
    return host, 80, path


def post_json(host, port, path, token, payload, timeout=10):
    data = json.dumps(payload).encode()
    s = socket.socket()
    s.settimeout(timeout)
    buf = b""
    try:
        s.connect((host, int(port)))
        head = (
            "POST %s HTTP/1.1\r\nHost: %s\r\nContent-Type: application/json\r\n"
            "X-Ingest-Token: %s\r\nContent-Length: %d\r\nConnection: close\r\n\r\n"
            % (path, host, token, len(data))
        )
        s.send(head.encode())
        s.send(data)
        while len(buf) < 256:
            try:
                c = s.recv(64)
            except OSError:
                break
            if not c:
                break
            buf += c
            if b"\r\n" in buf:
                break
    finally:
        s.close()
    line = buf.split(b"\r\n")[0].decode("utf-8", "replace")
    parts = line.split()
    try:
        return int(parts[1])
    except (IndexError, ValueError):
        return 0
