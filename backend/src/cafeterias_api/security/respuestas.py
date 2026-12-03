
"""Controles de seguridad de respuestas HTTP."""

from fastapi import FastAPI, Request
from starlette.responses import JSONResponse

from cafeterias_api.security.auditoria import (
    EventoSeguridad,
    ResultadoSeguridad,
    registrar_evento,
)


class PersistenciaNoConfigurada(RuntimeError):
    """Servicio cuya conexion de persistencia no esta configurada."""


async def responder_persistencia_no_configurada(
    request: Request,
    exc: PersistenciaNoConfigurada,
) -> JSONResponse:
    """Responder sin exponer detalles de configuracion."""

    registrar_evento(
        EventoSeguridad.ERROR_INTERNO,
        ResultadoSeguridad.FALLIDO,
        codigo_http=503,
    )

    return JSONResponse(
        status_code=503,
        content={
            "detail": "Servicio temporalmente no disponible"
        },
        headers={
            "Cache-Control": "no-store",
        },
    )


def configurar_respuestas_seguras(
    aplicacion: FastAPI,
) -> None:
    """Registrar encabezados y errores controlados."""

    aplicacion.add_exception_handler(
        PersistenciaNoConfigurada,
        responder_persistencia_no_configurada,
    )

    @aplicacion.middleware("http")
    async def encabezados_seguridad(request, call_next):
        respuesta = await call_next(request)

        respuesta.headers["X-Content-Type-Options"] = "nosniff"
        respuesta.headers["X-Frame-Options"] = "DENY"

        return respuesta
