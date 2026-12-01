import gc
import time

import config
import inverter
import net
import send
import store
import wdt

try:
    from machine import reset
except ImportError:
    reset = None

_BOOT = time.ticks_ms()
RESTARTS = 0


def _load_restarts():
    global RESTARTS
    try:
        with open("restarts") as f:
            RESTARTS = int(f.read().strip() or "0") + 1
    except OSError:
        RESTARTS = 1
    try:
        with open("restarts", "w") as f:
            f.write(str(RESTARTS))
    except OSError:
        pass


def build_cfg():
    return {
        "INV_SSID": config.INV_SSID, "INV_PASS": config.INV_PASS,
        "INV_HOST": config.INV_HOST, "INV_PORT": config.INV_PORT, "INV_PATH": config.INV_PATH,
        "NET_SSID": config.NET_SSID, "NET_PASS": config.NET_PASS,
        "INGEST_URL": config.INGEST_URL, "HEARTBEAT_URL": config.HEARTBEAT_URL,
        "INGEST_TOKEN": config.INGEST_TOKEN,
        "SCRAPER_ID": config.SCRAPER_ID, "SCRAPER_LABEL": getattr(config, "SCRAPER_LABEL", config.SCRAPER_ID),
        "REQ_TIMEOUT": config.REQ_TIMEOUT, "CONNECT_TIMEOUT": config.CONNECT_TIMEOUT,
        "BUFFER_FILE": config.BUFFER_FILE, "BUFFER_MAX": config.BUFFER_MAX,
        "POLL_SEC": config.POLL_SEC, "MAX_FAIL": config.MAX_FAIL_BEFORE_RESET, "NTP": config.NTP,
        "NIGHT_SEC": getattr(config, "NIGHT_SEC", 900),
        "RETRY_SEC": getattr(config, "RETRY_SEC", 60),
        "WDT_MS": getattr(config, "WDT_DEADLINE_MS", 180000),
    }


CFG = build_cfg()


def log(*a):
    if getattr(config, "LOG", True):
        print(*a)


def _sleep_feed(seconds):
    """Sleep in short slices, feeding the watchdog between them, so a long
    intentional sleep (e.g. night backoff) never trips the watchdog, while a
    genuine hang (no feeding) still does."""
    remaining = int(seconds)
    while remaining > 0:
        wdt.feed()
        step = min(30, remaining)
        try:
            time.sleep(step)
        except Exception:  # noqa: BLE001
            pass
        remaining -= step
    wdt.feed()


def do_read():
    """Return (status, data) where status is 'ok' | 'asleep' | 'transient'."""
    wdt.feed()
    ip = net.connect(CFG["INV_SSID"], CFG["INV_PASS"], CFG["CONNECT_TIMEOUT"])
    wdt.feed()
    if ip:
        try:
            s = inverter.read_sample(CFG)
            log("[read]", s)
            return "ok", s
        except Exception as e:  # noqa: BLE001
            log("[read] err", repr(e))
            return "transient", e
        finally:
            net.disconnect()
    present = net.scan_present(CFG["INV_SSID"])
    wdt.feed()
    if present is False:
        log("[read] AP absent -> inverter asleep")
        return "asleep", None
    # AP present but join failed, or scan unreliable -> transient (retry soon)
    log("[read] AP join failed (transient), present=", present)
    return "transient", "join-fail"


def _heartbeat(status, data):
    d = data if isinstance(data, dict) else {}
    reason = "asleep" if status == "asleep" else ("transient" if status == "transient" else None)
    online = status == "ok" and bool(d.get("inverter_ok"))
    return {
        "scraper_id": CFG["SCRAPER_ID"], "label": CFG["SCRAPER_LABEL"],
        "inverter_online": online, "watts": d.get("watts"), "today_kwh": d.get("today_kwh"),
        "logger_time": d.get("logger_time"), "sn": d.get("sn"),
        "rssi": net.rssi(), "free_heap": gc.mem_free(),
        "uptime_s": time.ticks_diff(time.ticks_ms(), _BOOT) // 1000,
        "restarts": RESTARTS, "reason": reason, "cause": wdt.cause_name(),
    }


def do_send(status, data):
    if not CFG["NET_PASS"]:
        log("[send] NET_PASS not set, skipping")
        return False
    if not net.connect(CFG["NET_SSID"], CFG["NET_PASS"], CFG["CONNECT_TIMEOUT"]):
        log("[send] LAN join failed (keeping buffer)")
        return False
    wdt.feed()
    ok = True
    try:
        if CFG["NTP"]:
            net.ntp()
        host, port, path = send.split_url(CFG["INGEST_URL"])
        pend = store.peek(CFG["BUFFER_FILE"])
        delivered = 0
        for rec in pend:
            payload = {
                "sn": rec.get("sn"), "logger_id": rec.get("logger_id"),
                "watts": rec.get("watts"), "today_kwh": rec.get("today_kwh"),
                "inverter_ok": rec.get("inverter_ok"), "logger_time": rec.get("logger_time"),
            }
            code = send.post_json(host, port, path, CFG["INGEST_TOKEN"], payload, CFG["REQ_TIMEOUT"])
            wdt.feed()
            if 200 <= code < 300:
                delivered += 1
            else:
                ok = False
                break
        if delivered:
            store.discard(CFG["BUFFER_FILE"], delivered)
        hb = _heartbeat(status, data)
        hhost, hport, hpath = send.split_url(CFG["HEARTBEAT_URL"])
        hcode = send.post_json(hhost, hport, hpath, CFG["INGEST_TOKEN"], hb, CFG["REQ_TIMEOUT"])
        log("[send] readings", delivered, "heartbeat", hcode, hb["reason"], "rssi", hb["rssi"])
    except Exception as e:  # noqa: BLE001
        log("[send] err", repr(e))
        ok = False
    finally:
        net.disconnect()
    return ok


def main():
    _load_restarts()
    fails = 0
    log("[boot] Helio ESP ->", CFG["INGEST_URL"], "restarts", RESTARTS, "cause", wdt.cause_name())
    log("[boot] watchdog", "on" if wdt.start(CFG["WDT_MS"]) else "off", "deadline_ms", CFG["WDT_MS"])
    while True:
        t0 = time.time()
        wdt.feed()
        status = "transient"
        try:
            status, data = do_read()
            if status == "ok" and isinstance(data, dict) and data.get("watts") is not None:
                store.enqueue(CFG["BUFFER_FILE"], data, CFG["BUFFER_MAX"])
                fails = 0
            elif status == "asleep":
                fails = 0
            else:
                fails += 1
            do_send(status, data)
            log("[status]", status, "buffered", store.count(CFG["BUFFER_FILE"]), "fails", fails)
        except Exception as e:  # noqa: BLE001  - never let an error escape to the REPL
            fails += 1
            log("[cycle-error]", repr(e))
        gc.collect()
        if fails >= CFG["MAX_FAIL"] and reset:
            log("[watchdog] reset after", fails, "fails")
            reset()
        wait = CFG["NIGHT_SEC"] if status == "asleep" else (CFG["RETRY_SEC"] if status == "transient" else CFG["POLL_SEC"])
        _sleep_feed(max(5, wait - (time.time() - t0)))


if __name__ == "__main__":
    try:
        main()
    except Exception as e:  # noqa: BLE001
        print("[fatal]", repr(e))
        if reset:
            reset()

