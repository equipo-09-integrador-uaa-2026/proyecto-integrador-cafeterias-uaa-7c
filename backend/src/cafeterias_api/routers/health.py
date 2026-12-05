"""Comprobaciones de vida y disponibilidad de FastAPI."""

import os

import psycopg
from fastapi import APIRouter, Response, status

router = APIRouter(tags=["Estado"])


def _modo() -> str:
    """Obtener el modo sin publicar conexiones privadas."""
    return os.getenv(
        "CATALOGO_DATA_SOURCE", "demo"
    ).strip().lower()


@router.get("/health")
def verificar_estado(respuesta: Response) -> dict[str, str]:
    """Liveness: informa configuracion sin consultar bases."""

    respuesta.headers["Cache-Control"] = "no-store"
    modo = _modo()

    if modo == "demo":
        return {
            "estado": "ok",
            "modo": "demostracion",
            "persistencia": "no_requerida",
        }

    if modo == "postgres_distribuido":
        variables = [
            "DATABASE_URL_N0",
            *[
                f"DATABASE_URL_PEDIDOS_N{n}"
                for n in range(1, 4)
            ],
        ]

        configurada = all(os.getenv(v) for v in variables)

        return {
            "estado": "ok",
            "modo": "postgresql_distribuido",
            "persistencia": (
                "configurada"
                if configurada
                else "no_configurada"
            ),
        }

    if modo == "postgres":
        return {
            "estado": "ok",
            "modo": "postgresql",
            "persistencia": (
                "configurada"
                if os.getenv("DATABASE_URL")
                else "no_configurada"
            ),
        }

    return {
        "estado": "ok",
        "modo": "configuracion_invalida",
        "persistencia": "desconocida",
    }


@router.get(
    "/ready",
    responses={
        503: {
            "description": "Persistencia PostgreSQL no disponible"
        }
    },
)
def verificar_disponibilidad(
    respuesta: Response,
) -> dict[str, str]:
    """Readiness: verifica conectividad PostgreSQL."""

    respuesta.headers["Cache-Control"] = "no-store"
    modo = _modo()

    if modo == "demo":
        return {
            "estado": "listo",
            "modo": "demostracion",
            "postgresql": "no_requerido",
        }

    if modo == "postgres_distribuido":
        variables = [
            "DATABASE_URL_N0",
            *[
                f"DATABASE_URL_PEDIDOS_N{n}"
                for n in range(1, 4)
            ],
        ]

        nombre_modo = "postgresql_distribuido"

    elif modo == "postgres":
        variables = ["DATABASE_URL"]
        nombre_modo = "postgresql"

    else:
        respuesta.status_code = (
            status.HTTP_503_SERVICE_UNAVAILABLE
        )

        return {
            "estado": "no_disponible",
            "postgresql": "no_configurado",
        }

    for variable in variables:

        dsn = os.getenv(variable)

        if not dsn:
            respuesta.status_code = (
                status.HTTP_503_SERVICE_UNAVAILABLE
            )

            return {
                "estado": "no_disponible",
                "postgresql": "no_configurado",
            }

        try:
            with psycopg.connect(
                dsn, connect_timeout=3
            ) as conexion:

                if conexion.execute(
                    "SELECT 1"
                ).fetchone() != (1,):

                    respuesta.status_code = (
                        status.HTTP_503_SERVICE_UNAVAILABLE
                    )

                    return {
                        "estado": "no_disponible",
                        "postgresql": "sin_respuesta",
                    }

        except (psycopg.Error, OSError, ValueError):

            respuesta.status_code = (
                status.HTTP_503_SERVICE_UNAVAILABLE
            )

            return {
                "estado": "no_disponible",
                "postgresql": "sin_conexion",
            }

    return {
        "estado": "listo",
        "modo": nombre_modo,
        "postgresql": "disponible",
    }