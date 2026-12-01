import time

try:
    from machine import Timer, reset
except ImportError:  # pragma: no cover
    Timer = None
    reset = None

_last = 0
_deadline = 180000
_timer = None


def feed():
    """Call often from the main loop; proves the loop is alive."""
    global _last
    _last = time.ticks_ms()


def _cb(_t):
    # Runs on the hardware timer even if the main loop is wedged.
    if reset and time.ticks_diff(time.ticks_ms(), _last) > _deadline:
        reset()  # hard reset on panic/hang


def start(deadline_ms=180000):
    global _deadline, _timer, _last
    _deadline = deadline_ms
    _last = time.ticks_ms()
    if Timer is None:
        return False
    try:
        _timer = Timer(0)
        _timer.init(period=5000, mode=Timer.PERIODIC, callback=_cb)
        return True
    except Exception:  # noqa: BLE001
        return False


def cause_name():
    try:
        import machine

        c = machine.reset_cause()
        for name in ("PWRON_RESET", "HARD_RESET", "WDT_RESET", "SOFT_RESET", "DEEPSLEEP_RESET"):
            if getattr(machine, name, None) == c:
                return name
        return str(c)
    except Exception:  # noqa: BLE001
        return "?"
