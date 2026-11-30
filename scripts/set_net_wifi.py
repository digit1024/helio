#!/usr/bin/env python3
"""Privately write the HOME_24G Wi-Fi credentials to esp/wificreds.py.

Run this YOURSELF in your own terminal so the password is typed on a hidden
prompt and never passes through logs, chat, shell history, or git. The file is
gitignored and mode 0600. After this, deploy with scripts/deploy_esp.sh.
"""
import getpass
import os
import pathlib
import sys

P = pathlib.Path(__file__).resolve().parents[1] / "esp" / "wificreds.py"


def main():
    ssid = input("WiFi SSID [HOME_24G]: ").strip() or "HOME_24G"
    pw = getpass.getpass("WiFi password (hidden): ")
    if not pw:
        sys.exit("empty password - aborted")
    P.write_text("WIFI_SSID = %r\nWIFI_PASSWORD = %r\n" % (ssid, pw))
    os.chmod(P, 0o600)
    print("wrote", P, "(mode 600, gitignored). Password was not displayed or stored in git.")


if __name__ == "__main__":
    main()
