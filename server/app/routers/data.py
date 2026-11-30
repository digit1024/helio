import csv
import io

from fastapi import APIRouter, Depends
from fastapi.responses import Response

from .. import aggregate as agg
from ..config import get_settings
from ..deps import current_user, db_conn

router = APIRouter(dependencies=[Depends(current_user)])


@router.get("/status")
def status(conn=Depends(db_conn)):
    return agg.get_status(conn, get_settings())


@router.get("/scrapers")
def scrapers(conn=Depends(db_conn)):
    return {"items": agg.get_scrapers(conn, get_settings())}


@router.get("/overview/today")
def overview_today(conn=Depends(db_conn)):
    return agg.get_today_overview(conn, get_settings())


@router.get("/day")
def day(date: str | None = None, conn=Depends(db_conn)):
    return agg.get_day(conn, date or agg._latest_date(conn))


@router.get("/month")
def month(month: str | None = None, conn=Depends(db_conn)):
    return agg.get_month(conn, get_settings(), month or agg._latest_date(conn)[:7])


@router.get("/year")
def year(year: str | None = None, conn=Depends(db_conn)):
    return agg.get_year(conn, get_settings(), year or agg._latest_date(conn)[:4])


@router.get("/summary")
def summary(conn=Depends(db_conn)):
    return agg.get_summary(conn, get_settings())


@router.get("/series")
def series(start: str | None = None, end: str | None = None, bucket: str = "hr1", conn=Depends(db_conn)):
    d = agg._latest_date(conn)
    return agg.get_series(conn, start or d, end or d, bucket)


@router.get("/readings")
def readings(date: str | None = None, limit: int = 200, offset: int = 0, conn=Depends(db_conn)):
    return agg.get_readings_page(conn, date or agg._latest_date(conn), min(limit, 1000), offset)


@router.get("/export.csv")
def export_csv(year: str | None = None, conn=Depends(db_conn)):
    y = year or agg._latest_date(conn)[:4]
    buf = io.StringIO()
    w = csv.writer(buf)
    for row in agg.iter_year_csv(conn, y):
        w.writerow(row)
    return Response(
        content=buf.getvalue(), media_type="text/csv",
        headers={"Content-Disposition": f'attachment; filename="helio-{y}.csv"'},
    )
