import time

import network


def _sta():
    w = network.WLAN(network.STA_IF)
    if not w.active():
        w.active(True)
    return w


def connect(ssid, key, timeout=20, retries=2):
    """Join an SSID, reusing an existing link, retrying on a weak/flaky signal.
    Keeps the radio powered (no active(False)) to avoid re-association cost."""
    w = _sta()
    for _ in range(retries):
        if w.isconnected():
            try:
                if w.ssid() == ssid:
                    time.sleep(0.5)
                    return w.ifconfig()[0]
            except OSError:
                pass
            try:
                w.disconnect()
            except OSError:
                pass
            time.sleep(0.5)
        try:
            w.connect(ssid, key)
        except OSError:
            pass
        t = time.time()
        while not w.isconnected():
            if time.time() - t > timeout:
                break
            time.sleep(0.3)
        if w.isconnected():
            time.sleep(0.8)
            return w.ifconfig()[0]
    return None


def disconnect():
    w = _sta()
    try:
        if w.isconnected():
            w.disconnect()
    except OSError:
        pass


def rssi():
    try:
        return _sta().status("rssi")
    except OSError:
        return None


def scan_present(ssid):
    """True/False if the AP is visible; None if scanning itself failed."""
    w = _sta()
    target = ssid.encode()
    for _ in range(2):
        try:
            return any(n[0] == target for n in w.scan())
        except OSError:
            time.sleep(1.5)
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
