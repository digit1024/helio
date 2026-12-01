from typing import Optional

from pydantic import BaseModel, Field


class IngestIn(BaseModel):
    sn: str = Field(min_length=1)
    watts: int
    today_kwh: float
    inverter_ok: bool
    logger_id: Optional[str] = None
    logger_time: Optional[str] = None


class LoginIn(BaseModel):
    username: str
    password: str


class HeartbeatIn(BaseModel):
    scraper_id: str = Field(min_length=1)
    inverter_online: bool
    watts: Optional[int] = None
    today_kwh: Optional[float] = None
    logger_time: Optional[str] = None
    sn: Optional[str] = None
    label: Optional[str] = None
    rssi: Optional[int] = None
    free_heap: Optional[int] = None
    uptime_s: Optional[int] = None
    restarts: Optional[int] = None
    reason: Optional[str] = None
    cause: Optional[str] = None


class TokenOut(BaseModel):
    access_token: str
    token_type: str = "bearer"
    expires_in: int
    user: dict


class ErrorDetail(BaseModel):
    code: str
    message: str
    details: dict = {}
