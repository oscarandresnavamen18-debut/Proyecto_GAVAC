FROM python:3.12-slim
WORKDIR /app
ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1
RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    && rm -rf /var/lib/apt/lists/*
COPY backend/requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
RUN useradd --create-home --shell /usr/sbin/nologin appuser
COPY --chown=appuser:appuser backend/ .
USER appuser
EXPOSE 8080
CMD ["sh", "-c", "python -c \"import time, os, psycopg; url=os.getenv('DATABASE_URL','').replace('postgresql+psycopg://','postgresql://'); [time.sleep(2) for _ in range(15) if url and not (lambda: [True if psycopg.connect(url, connect_timeout=3) else False])()]\" 2>/dev/null || true; alembic -c /app/alembic.ini upgrade head && uvicorn app.main:app --host 0.0.0.0 --port ${PORT:-8080}"]
