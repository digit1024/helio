#!/usr/bin/env python3
"""Generate a .env with strong secrets for Helio. Idempotent: skips if .env exists
unless --force. Prints the admin password + ingest token to copy into esp/config.py."""
import argparse
import pathlib
import secrets
import string

ROOT = pathlib.Path(__file__).resolve().parents[1]
P = ROOT / ".env"
ALPH = string.ascii_letters + string.digits


def token(n):
    return "".join(secrets.choice(ALPH) for _ in range(n))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--force", action="store_true")
    a = ap.parse_args()
    if P.exists() and not a.force:
        raise SystemExit(f"{P} already exists; use --force to overwrite")

    admin_pw = token(16)
    ingest = token(48)
    jwt = token(64)
    body = (
        "INGEST_TOKEN=%s\nJWT_SECRET=%s\nADMIN_USER=admin\nADMIN_PASSWORD=%s\n"
        "ADMIN_PASSWORD_HASH=\nSQLITE_PATH=/data/zeveresp.db\nSTATIC_DIR=/srv/static\n"
        "JWT_TTL_SECONDS=604800\nPOLL_SEC=300\nSTALE_FACTOR=2.0\nRATED_CAPACITY_W=8000\n"
        "GRID_CO2_KG_PER_KWH=0.4\nEV_KWH_PER_KM=0.2\nTREE_CO2_KG_PER_YEAR=21.0\n" % (ingest, jwt, admin_pw)
    )
    P.write_text(body)
    print("wrote", P)
    print("ADMIN_USER = admin")
    print("ADMIN_PASSWORD =", admin_pw)
    print("INGEST_TOKEN =", ingest, "  <-- also put in esp/config.py")


if __name__ == "__main__":
    main()
