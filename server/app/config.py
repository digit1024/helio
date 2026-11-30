from functools import lru_cache

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", env_file_encoding="utf-8", extra="ignore")

    sqlite_path: str = "./data/zeveresp.db"

    jwt_secret: str = "dev-insecure-secret"
    jwt_alg: str = "HS256"
    jwt_ttl_seconds: int = 60 * 60 * 24 * 7

    ingest_token: str = "dev-insecure-token"

    admin_user: str = "admin"
    admin_password: str = "dev-admin-password"
    admin_password_hash: str = ""

    poll_sec: int = 300
    stale_factor: float = 2.0
    heartbeat_stale_factor: float = 2.5
    night_sec: int = 900
    grid_co2_kg_per_kwh: float = 0.4
    ev_kwh_per_km: float = 0.2
    tree_co2_kg_per_year: float = 21.0
    rated_capacity_w: int = 8000

    static_dir: str = "./static"

    @property
    def version(self) -> str:
        from . import __version__

        return __version__


@lru_cache
def get_settings() -> Settings:
    return Settings()
