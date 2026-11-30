import time

import network


def _sta():
    w = network.WLAN(network.STA_IF)
    w.active(True)
    return w


def connect(ssid, key, timeout=20):
    w = _sta()
    if not w.isconnected():
        w.connect(ssid, key)
    t = time.time()
    while not w.isconnected():
        if time.time() - t > timeout:
            return None
        time.sleep(0.3)
    time.sleep(1.0)  # let the link settle before first socket use
    return w.ifconfig()[0]


def disconnect():
    w = _sta()
    try:
        if w.isconnected():
            w.disconnect()
    except OSError:
        pass
    w.active(False)
    time.sleep(0.3)


def is_connected():
    try:
        return _sta().isconnected()
    except OSError:
        return False


def rssi():
    try:
        return _sta().status("rssi")
    except OSError:
        return None


def ntp():
    try:
        import ntptime

        ntptime.host = "pool.ntp.org"
        ntptime.timeout = 5
        ntptime.settime()
        return True
    except Exception as e:  # noqa: BLE001
        print("[net] ntp fail", repr(e))
        return False


def scan_present(ssid):
    """Return True/False if AP is visible, or None if scan itself failed."""
    w = _sta()
    target = ssid.encode()
    for _ in range(2):
        try:
            return any(n[0] == target for n in w.scan())
        except OSError:
            time.sleep(1.5)
    return None
