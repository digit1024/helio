from fastapi import APIRouter, Depends

from ..aggregate import heartbeat, ingest_reading
from ..config import get_settings
from ..deps import db_conn, require_ingest
from ..models import HeartbeatIn, IngestIn

router = APIRouter()


@router.post("/ingest", dependencies=[Depends(require_ingest)])
def ingest(body: IngestIn, conn=Depends(db_conn)):
    res = ingest_reading(conn, body, get_settings())
    return {"ok": True, "received_at": res["received_at"], "duplicate": res["status"] == "duplicate"}


@router.post("/scraper/heartbeat", dependencies=[Depends(require_ingest)])
def scraper_heartbeat(body: HeartbeatIn, conn=Depends(db_conn)):
    res = heartbeat(conn, body, get_settings())
    return {"ok": True, **res}
