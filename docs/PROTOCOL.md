# Inverter logger protocol — `home.cgi` (reverse‑engineered, live‑verified)

Device: **Zeversolar Evershine TLC8000** behind a **ZeverCom WiFi logger**
(MXCHIP module, Server header `MXCHIP`, Hardware `M11`, Software `16B21-663R+16B21-658R`).
Source: our own captures over the logger's config AP + the portal's own JS parser +
corroborated by the PVOutput community thread (same `M11` hardware).

## Access
- Join AP **`ZEVERSOLAR-0080`** (default password **`zeversolar`**).
- Logger = gateway **`160.190.0.1`** (ESP gets `160.190.0.2`). No internet on this AP.
- `GET http://160.190.0.1/home.cgi`
  - **Must use HTTP/1.1** (HTTP/1.0 → `505 HTTP Version Not Supported`).
  - Response body is **plain text**, one field per `\n`-separated line, `Content-Type: text/html`. Not gzipped.
- Config portal pages (`/`, `/home.html`) are **gzip**; other cgis (`/server.cgi`, `/status.cgi`, …) 404 → no user-settable cloud server.

## Field map (0‑based index after `response.split("\n")`)
| idx | Meaning | portal id / use | example |
|---|---|---|---|
| 0 | wifi enable flag | `enable_wifi()` | `1` |
| 1 | sn/id layout flag | 0/3 → SN box, else ID box | `1` |
| 2 | **logger ID (SN)** | `#sn`, `#id` | `EAB000000000` |
| 3 | **cloud key** | `#key` | `XXXXXXXXXXXXXXXX` |
| 4 | **hardware version** | `#hv` | `M11` |
| 5 | **software version** | `#sv` | `16B21-663R+16B21-658R` |
| 6 | **logger time** `HH:MM DD/MM/YYYY` | `#time` | `13:51 30/11/2026` |
| 7 | **ZeverCloud status** (`OK*`/`Error`) | comm w/ cloud | `Error` (dead server) |
| 8 | **number of inverters** `row` | loop count | `1` |
| 9 | **inverter SN** | inv row col0 | `SX00000000000000` |
| **10** | **Pac — current power (W)** | inv row col1 | `74` |
| **11** | **E_Today (kWh)** | inv row col2 | `0.40` |
| 12 | **inverter status** (`OK*`/error) | inv row col3 | `OK` |
| 13 | grid energy-meter present? | `meter` show if `OK` | `Error` (no meter) |
| 14.. | if meter `OK`: meter Pac, E_Total In, E_Total Out | `#m_p/#m_in/#m_out` | — |

The portal fills rows from idx 9 onward as groups of 4 (sn, Pac, E_Today, status).
PVOutput notes it as 1‑based: "line 11 = watts, line 12 = kWh" (== idx 10, 11).

## Parsing rules
```python
L = body.split("\n")
logger_id = L[2]; sn_inv = L[9]
watts     = int(L[10])
inverter_ok = L[12].startswith("OK")
cloud_ok    = L[7].startswith("OK")
logger_time = L[6]                 # HH:MM DD/MM/YYYY, device-local, reference only
# E_Today firmware-decimal quirk: single-digit fraction means tenths were zero-stripped
def fix_kwh(s):
    a, _, b = s.partition(".")
    if len(b) == 1: b = "0" + b      # "0.4" -> "0.04"  (NOT 0.4)
    return float(a + "." + b) if b else float(a)
today_kwh = fix_kwh(L[11])
```
⚠️ kWh quirk: firmware prints `42.8, 42.9, 42.10, 42.11…`; a single-digit fraction is
`hundredths` with the leading zero stripped (`0.4` → `0.04`). Two-digit values (`0.40`)
are already correct. Apply `fix_kwh`.

## Inverter sleep / night
After dark the inverter stops: idx 12 status → not `OK` (or watts 0), so treat
`inverter_online = L[12].startswith("OK")`. Daily energy is a MAX over E_Today so night
zeros don't corrupt totals.

## Control (do NOT use)
`POST inv_ctrl.cgi` with `sn=<inv_sn>&mode=0|1` **switches the inverter on/off**.
Read-only project; never call it.

## Reproduce (MicroPython, via mpremote)
```python
import network, socket
w=network.WLAN(network.STA_IF); w.active(True); w.connect("ZEVERSOLAR-0080","zeversolar")
while not w.isconnected(): pass
s=socket.socket(); s.connect(("160.190.0.1",80))
s.send(b"GET /home.cgi HTTP/1.1\r\nHost: 160.190.0.1\r\nConnection: close\r\n\r\n")
d=b""
while True:
    c=s.recv(250)
    if not c: break
    d+=c
body=d.split(b"\r\n\r\n",1)[1].decode().split("\n")
print(body[10], "W", body[11], "kWh today")   # -> 74 W 0.40 kWh today
```

## Reference values (from live read, 30 Nov 2026)
Pac = 74 W · E_Today = 0.40 kWh · logger ID `EAB000000000` · cloud `Error` · inverter `OK`.
