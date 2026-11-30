from contextlib import asynccontextmanager
from pathlib import Path

from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse, JSONResponse
from fastapi.staticfiles import StaticFiles
from starlette.exceptions import HTTPException as StarletteHTTPException

from .config import get_settings
from .db import init_db
from .routers import auth, data, ingest


@asynccontextmanager
async def lifespan(app: FastAPI):
    init_db()
    yield


def create_app() -> FastAPI:
    settings = get_settings()
    app = FastAPI(title="Helio API", version=settings.version, lifespan=lifespan)
    app.add_middleware(
        CORSMiddleware, allow_origins=["*"], allow_methods=["*"],
        allow_headers=["*"], allow_credentials=True,
    )

    @app.middleware("http")
    async def cache_headers(request, call_next):
        resp = await call_next(request)
        p = request.url.path
        if p.startswith("/api") or p == "/healthz":
            resp.headers["Cache-Control"] = "no-store"
        elif p in ("/", "/index.html") or p.endswith(".html"):
            resp.headers["Cache-Control"] = "no-store"
        elif p.endswith(".js"):
            resp.headers["Cache-Control"] = "no-cache, must-revalidate"
        elif p.startswith("/assets") or p.startswith("/canvaskit"):
            resp.headers.setdefault("Cache-Control", "public, max-age=3600")
        return resp

    app.include_router(auth.router, prefix="/api/v1", tags=["auth"])
    app.include_router(ingest.router, prefix="/api/v1", tags=["ingest"])
    app.include_router(data.router, prefix="/api/v1", tags=["data"])

    @app.get("/healthz")
    def healthz():
        return {"ok": True, "version": settings.version}

    @app.exception_handler(StarletteHTTPException)
    async def http_exc(_, exc: StarletteHTTPException):
        detail = exc.detail
        body = {"error": detail} if isinstance(detail, dict) else {
            "error": {"code": str(exc.status_code), "message": str(detail)}
        }
        return JSONResponse(status_code=exc.status_code, content=body)

    static = Path(settings.static_dir)
    if static.is_dir():
        for sub in ("assets", "canvaskit"):
            d = static / sub
            if d.is_dir():
                app.mount(f"/{sub}", StaticFiles(directory=str(d)), name=sub)

        root = static.resolve()
        index = static / "index.html"

        @app.get("/{full_path:path}", include_in_schema=False)
        async def spa(full_path: str):
            if full_path.startswith("api/") or full_path in (
                "healthz", "docs", "redoc", "openapi.json",
            ):
                raise HTTPException(status_code=404)
            if full_path:
                f = (static / full_path).resolve()
                if f.is_file() and f.is_relative_to(root):
                    return FileResponse(f)
            if index.is_file():
                return FileResponse(index)
            raise HTTPException(status_code=404)

    return app


app = create_app()
