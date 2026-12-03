
FROM python:3.11-slim-bookworm

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

WORKDIR /app

# Instalar el proyecto y sus dependencias.
COPY pyproject.toml /app/pyproject.toml
COPY src /app/src

RUN python -m pip install --no-cache-dir . \
    && mkdir -p /app/uploads/productos \
    && chown -R 10001:10001 /app/uploads

# Ejecutar FastAPI sin privilegios de root.
USER 10001:10001

EXPOSE 8000

CMD ["python", "-m", "uvicorn", "cafeterias_api.main:app", "--host", "0.0.0.0", "--port", "8000"]
