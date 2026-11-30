import jwt
from fastapi import Header, HTTPException

from .config import get_settings
from .db import get_conn
from .security import decode_token


def db_conn():
    conn = get_conn()
    try:
        yield conn
    finally:
        conn.close()


def current_user(authorization: str = Header(default="")) -> str:
    settings = get_settings()
    if not authorization.lower().startswith("bearer "):
        raise HTTPException(status_code=401, detail={"code": "unauthorized", "message": "Missing bearer token"})
    token = authorization.split(" ", 1)[1].strip()
    try:
        payload = decode_token(token, settings)
    except jwt.PyJWTError:
        raise HTTPException(status_code=401, detail={"code": "unauthorized", "message": "Invalid or expired token"})
    return payload["sub"]


def require_ingest(x_ingest_token: str = Header(default="")) -> None:
    settings = get_settings()
    import hmac

    if not hmac.compare_digest(x_ingest_token or "", settings.ingest_token):
        raise HTTPException(status_code=401, detail={"code": "unauthorized", "message": "Bad ingest token"})
