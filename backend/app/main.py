from contextlib import asynccontextmanager
import os
from fastapi import FastAPI, Depends, Response, status
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import text
from sqlalchemy.orm import Session

from app.core.config import settings
from app.core.db import get_db, SessionLocal
from app.core.security import hash_password
from app.models import User, UserRole
from app.routers import (
    alerts, animals, auth, breeding, dashboard, events, exits, farms, health_records, inventory, lots,
    production, reports, social_auth, users,
)


@asynccontextmanager
async def lifespan(app: FastAPI):
    # Asegurar que exista al menos un usuario administrador al arrancar (solo en producción)
    env_name = os.getenv("ENVIRONMENT", settings.environment).strip().lower()
    if env_name == "production":
        try:
            db = SessionLocal()
            admin_email = os.getenv("SEED_ADMIN_EMAIL", "admin@ganadera.com")
            admin_password = os.getenv("SEED_ADMIN_PASSWORD", "Password123Secure!")
            existing_admin = db.query(User).filter(User.email == admin_email).first()
            if not existing_admin:
                admin_user = User(
                    email=admin_email,
                    full_name="Administrador GAVAC",
                    hashed_password=hash_password(admin_password),
                    role=UserRole.ADMIN,
                    is_active=True,
                )
                db.add(admin_user)
                db.commit()
                print(f"🚀 Admin user created automatically on startup (production): {admin_email}")
            db.close()
        except Exception as e:
            print(f"⚠️ Could not verify/create initial admin user on startup: {e}")

    yield


app = FastAPI(title="Gestión Ganadera API", lifespan=lifespan)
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
):
    app.include_router(router)
