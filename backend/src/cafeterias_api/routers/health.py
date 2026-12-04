"""Comprobaciones de vida y disponibilidad de FastAPI."""

import os

import psycopg
from fastapi import APIRouter, Response, status

router = APIRouter(tags=["Estado"])


def _modo() -> str:
    """Obtener el modo configurado sin publicar conexiones privadas."""
    return os.getenv("CATALOGO_DATA_SOURCE", "demo").strip().lower()


@router.get("/health")
def verificar_estado(respuesta: Response) -> dict[str, str]:
    """Liveness: informa configuracion; no consulta bases de datos."""
    respuesta.headers["Cache-Control"] = "no-store"
    modo = _modo()
    if modo == "demo":
        return {"estado": "ok", "modo": "demostracion", "persistencia": "no_requerida"}
    if modo == "postgres":
        return {
            "estado": "ok",
            "modo": "postgresql",
            "persistencia": (
                "configurada" if os.getenv("DATABASE_URL") else "no_configurada"
            ),
        }
    return {"estado": "ok", "modo": "configuracion_invalida", "persistencia": "desconocida"}


@router.get(
    "/ready",
    responses={503: {"description": "Persistencia PostgreSQL no disponible"}},
)
def verificar_disponibilidad(respuesta: Response) -> dict[str, str]:
    """Readiness de catalogo: verifica PostgreSQL solo en modo postgres."""
    respuesta.headers["Cache-Control"] = "no-store"
    modo = _modo()
    if modo == "demo":
        return {"estado": "listo", "modo": "demostracion", "postgresql": "no_requerido"}

    dsn = os.getenv("DATABASE_URL")
    if modo != "postgres" or not dsn:
        respuesta.status_code = status.HTTP_503_SERVICE_UNAVAILABLE
        return {"estado": "no_disponible", "postgresql": "no_configurado"}

    try:
        with psycopg.connect(dsn, connect_timeout=3) as conexion:
            if conexion.execute("SELECT 1").fetchone() != (1,):
                respuesta.status_code = status.HTTP_503_SERVICE_UNAVAILABLE
                return {"estado": "no_disponible", "postgresql": "sin_respuesta"}
    except (psycopg.Error, OSError, ValueError):
        respuesta.status_code = status.HTTP_503_SERVICE_UNAVAILABLE
        return {"estado": "no_disponible", "postgresql": "sin_conexion"}

    return {"estado": "listo", "modo": "postgresql", "postgresql": "disponible"}
