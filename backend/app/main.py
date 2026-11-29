from fastapi import FastAPI, Depends, Response, status
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import text
from sqlalchemy.orm import Session

from app.core.config import settings
from app.core.db import get_db
from app.routers import (
    alerts,
    animals,
    auth,
    breeding,
    dashboard,
    events,
    exits,
    farms,
    health_records,
    inventory,
    lots,
    owner,
    production,
    reports,
    social_auth,
    users,
)

app = FastAPI(title="Gestión Ganadera API")
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.allowed_cors_origins,
    allow_origin_regex=r"https?://(localhost|127\.0\.0\.1|10\.0\.2\.2)(:\d+)?|https://.*\.vercel\.app",
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/health", tags=["Salud"])
def health(db: Session = Depends(get_db)):
    try:
        db.execute(text("SELECT 1"))
        return {"status": "ok", "service": "gestion-ganadera-api", "database": "connected"}
    except Exception as error:
        return Response(
            content=f'{{"status":"error","service":"gestion-ganadera-api","database":"disconnected","detail":"{error}"}}',
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            media_type="application/json",
        )


for router in (
    auth.router,
    farms.router,
    dashboard.router,
    alerts.router,
    animals.router,
    lots.router,
    exits.router,
    events.router,
    inventory.router,
    production.router,
    health_records.router,
    breeding.router,
    reports.router,
    social_auth.router,
    users.router,
    owner.router,
):
    app.include_router(router)