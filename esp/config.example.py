# esp/config.example.py -> copy to esp/config.py (gitignored) and fill in.
# Flashed to the ESP8266; loaded by main.py on boot.

# --- Inverter read network (the logger's config AP) ---
INV_SSID = "ZEVERSOLAR-0080"
INV_PASS = "zeversolar"
INV_HOST = "160.190.0.1"        # logger = AP gateway
INV_PORT = 80
INV_PATH = "/home.cgi"

# --- Dashboard send network (LAN) ---
NET_SSID = "HOME_24G"          # MUST be a 2.4 GHz SSID (ESP8266 is 2.4 GHz only)
NET_PASS = ""                   # leave empty; real password goes in esp/wificreds.py
try:
    import wificreds as _wc
    NET_SSID = getattr(_wc, "WIFI_SSID", NET_SSID)
    NET_PASS = getattr(_wc, "WIFI_PASSWORD", NET_PASS)
except ImportError:
    pass
SERVER_BASE = "http://helio.local:8081"   # your Helio server host:port on the home Wi-Fi
INGEST_URL = SERVER_BASE + "/api/v1/ingest"
INGEST_TOKEN = "same-value-as-.env-INGEST_TOKEN"

# --- Timing ---
POLL_SEC = 300                  # fixed interval, 24/7
NIGHT_SEC = 900                 # backoff when the inverter AP is genuinely absent
RETRY_SEC = 60                  # quick retry on transient join/read failures
WDT_DEADLINE_MS = 180000        # hard reset if the loop stalls this long (3 min)
CONNECT_TIMEOUT = 20            # per Wi-Fi join
REQ_TIMEOUT = 8                 # socket timeout
NTP = True                      # resync clock while on the LAN (has internet)

# --- Buffer / resilience ---
BUFFER_FILE = "pending.jsonl"
BUFFER_MAX = 2000               # cap queued readings (evict oldest)
MAX_FAIL_BEFORE_RESET = 30      # consecutive hard errors -> machine.reset()
LOG = True
