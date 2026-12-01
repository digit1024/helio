import os

try:
    import json
except ImportError:
    import ujson as json


def _read(path):
    out = []
    try:
        with open(path) as f:
            for line in f:
                line = line.strip()
                if line:
                    try:
                        out.append(json.loads(line))
                    except ValueError:
                        pass  # skip a torn/partial line
    except OSError:
        pass
    return out


def _write(path, lines):
    """Atomic: write to a temp file then rename over the target, so a reboot
    mid-write can never truncate the buffer (littlefs rename is atomic)."""
    tmp = path + ".tmp"
    with open(tmp, "w") as f:
        for r in lines:
            f.write(json.dumps(r))
            f.write("\n")
        f.flush()
    try:
        os.rename(tmp, path)
    except OSError:
        with open(path, "w") as f:  # fallback if rename unsupported
            for r in lines:
                f.write(json.dumps(r))
                f.write("\n")
        try:
            os.remove(tmp)
        except OSError:
            pass


def count(path):
    return len(_read(path))


def peek(path, limit=None):
    lines = _read(path)
    return lines[:limit] if limit else lines


def enqueue(path, rec, maxn=2000):
    lines = _read(path)
    lines.append(rec)
    if len(lines) > maxn:
        lines = lines[-maxn:]
    _write(path, lines)
    return len(lines)


def discard(path, n):
    if n <= 0:
        return count(path)
    _write(path, _read(path)[n:])
    return count(path)
