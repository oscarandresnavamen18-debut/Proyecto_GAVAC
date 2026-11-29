
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker, declarative_base
from app.core.config import settings

db_url = getattr(settings, "database_url", None)
if not db_url or str(db_url).strip().lower() in {"none", "null", "undefined", ""}:
    raise RuntimeError(
        "DATABASE_URL no está configurada o es inválida. "
        "Asegúrate de definir la variable de entorno DATABASE_URL o el archivo .env."
    )

DATABASE_URL = str(db_url).strip()

if DATABASE_URL.startswith("sqlite"):
    engine = create_engine(
        DATABASE_URL,
        connect_args={"check_same_thread": False},
    )
else:
    engine = create_engine(
        DATABASE_URL,
        pool_pre_ping=True,
        pool_recycle=300,
        pool_timeout=10,
        pool_size=5,
        max_overflow=10,
    )

SessionLocal = sessionmaker(
    autocommit=False,
    autoflush=False,
    bind=engine,
)

Base = declarative_base()


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()
