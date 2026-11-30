from fastapi import APIRouter, Depends, HTTPException

from ..config import get_settings
from ..deps import current_user
from ..models import LoginIn
from ..security import create_token, verify_password, effective_admin_hash

router = APIRouter()


@router.post("/login")
def login(body: LoginIn):
    settings = get_settings()
    ok_user = body.username == settings.admin_user
    ok_pass = verify_password(body.password, effective_admin_hash(settings))
    if not (ok_user and ok_pass):
        raise HTTPException(status_code=401, detail={"code": "unauthorized", "message": "Invalid credentials"})
    return {
        "access_token": create_token(settings.admin_user, settings),
        "token_type": "bearer",
        "expires_in": settings.jwt_ttl_seconds,
        "user": {"username": settings.admin_user},
    }


@router.get("/me")
def me(user: str = Depends(current_user)):
    return {"username": user}
