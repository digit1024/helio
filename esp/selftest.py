import config
import inverter
import net
import store

P = "selftest.jsonl"


def run():
    print("=== Helio ESP selftest ===")
    print("[1] connect AP", config.INV_SSID)
    ip = net.connect(config.INV_SSID, config.INV_PASS, config.CONNECT_TIMEOUT)
    print("    AP ip:", ip)
    if ip:
        try:
            body = inverter.http_get(config.INV_HOST, config.INV_PORT, config.INV_PATH, config.REQ_TIMEOUT)
            print("[2] home.cgi lines:", len(body.split(chr(10))))
            print("    parsed:", inverter.parse(body))
        except Exception as e:  # noqa: BLE001
            print("[2] fetch err", repr(e))
        net.disconnect()
    else:
        print("[2] skipped (no AP)")
    try:
        store._write(P, [])
        store.enqueue(P, {"sn": "X", "watts": 74, "today_kwh": 0.4}, config.BUFFER_MAX)
        store.enqueue(P, {"sn": "X", "watts": 80}, config.BUFFER_MAX)
        n2 = store.count(P)
        store.discard(P, 1)
        n1 = store.count(P)
        left = store.peek(P)
        import os
        os.remove(P)
        print("[3] store ok:", n2 == 2 and n1 == 1 and left[0]["watts"] == 80)
    except Exception as e:  # noqa: BLE001
        print("[3] store err", repr(e))
    if config.NET_PASS:
        print("[4] LAN connect", config.NET_SSID)
        lip = net.connect(config.NET_SSID, config.NET_PASS, config.CONNECT_TIMEOUT)
        print("    LAN ip:", lip, " -> send test needs a buffered reading; run main.py for live loop")
        net.disconnect()
    else:
        print("[4] no LAN password -> run scripts/set_net_wifi.py, then scripts/deploy_esp.sh")
    print("=== selftest done ===")


run()
