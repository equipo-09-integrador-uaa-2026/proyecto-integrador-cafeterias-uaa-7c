
"""Manejadores de errores de la API sujetos a auditoria."""

from fastapi import FastAPI, Request
from fastapi.exception_handlers import (
    request_validation_exception_handler,
)
from fastapi.exceptions import RequestValidationError
from starlette.responses import JSONResponse

from cafeterias_api.security.auditoria import (
    EventoSeguridad,
    OperacionSeguridad,
    ResultadoSeguridad,
    registrar_evento,
)

OPERACIONES_AUDITADAS = {
    "iniciar_sesion": OperacionSeguridad.LOGIN,
    "registrar_producto": OperacionSeguridad.CREAR_PRODUCTO,
    "editar_producto": OperacionSeguridad.EDITAR_PRODUCTO,
    "actualizar_menu": OperacionSeguridad.MODIFICAR_MENU,
    "registrar_pedido": OperacionSeguridad.CREAR_PEDIDO,
    "actualizar_estado_pedido": (
        OperacionSeguridad.MODIFICAR_ESTADO_PEDIDO
    ),
    "publicar_pregunta": OperacionSeguridad.PUBLICAR_PREGUNTA,
    "publicar_respuesta": OperacionSeguridad.PUBLICAR_RESPUESTA,
    "obtener_mi_perfil": OperacionSeguridad.CONSULTAR_PERFIL,
    "listar_mis_pedidos": (
        OperacionSeguridad.CONSULTAR_HISTORIAL_PEDIDOS
    ),
    "obtener_mi_pedido": (
        OperacionSeguridad.CONSULTAR_DETALLE_PEDIDO
    ),
        "buscar_usuario_admin": (
        OperacionSeguridad.BUSCAR_USUARIO_ADMIN
    ),
    "listar_responsables_admin": (
        OperacionSeguridad.LISTAR_RESPONSABLES
    ),
    "asignar_responsable_admin": (
        OperacionSeguridad.ASIGNAR_RESPONSABLE
    ),
    "revocar_responsable_admin": (
        OperacionSeguridad.REVOCAR_RESPONSABLE
    ),
        "subir_imagen_producto": (
        OperacionSeguridad.SUBIR_IMAGEN_PRODUCTO
    ),
}


def obtener_operacion(
    request: Request,
) -> OperacionSeguridad | None:
    """Identificar una operacion sin registrar la URL recibida."""

    ruta = request.scope.get("route")
    nombre_ruta = getattr(ruta, "name", None)

    return OPERACIONES_AUDITADAS.get(nombre_ruta)


async def auditar_error_validacion(
    request: Request,
    exc: RequestValidationError,
) -> JSONResponse:
    """Registrar validaciones rechazadas sin guardar entradas."""

    operacion = obtener_operacion(request)

    if operacion is not None:
        registrar_evento(
            EventoSeguridad.VALIDACION_RECHAZADA,
            ResultadoSeguridad.FALLIDO,
            operacion=operacion,
            codigo_http=422,
        )

    ruta = request.scope.get("route")
    nombre_ruta = getattr(ruta, "name", None)

    if nombre_ruta in {"registrar_usuario", "iniciar_sesion"}:
        errores = [
            {
                "loc": list(error["loc"]),
                "msg": error["msg"],
                "type": error["type"],
            }
            for error in exc.errors()
        ]

        return JSONResponse(
            status_code=422,
            content={"detail": errores},
        )

    return await request_validation_exception_handler(
        request,
        exc,
    )


async def auditar_error_interno(
    request: Request,
    exc: Exception,
) -> JSONResponse:
    """Registrar errores inesperados sin revelar su contenido."""

    operacion = obtener_operacion(request)

    registrar_evento(
        EventoSeguridad.ERROR_INTERNO,
        ResultadoSeguridad.FALLIDO,
        operacion=operacion,
        codigo_http=500,
    )

    return JSONResponse(
        status_code=500,
        content={
            "detail": "Error interno del servidor",
        },
        headers={
            "X-Content-Type-Options": "nosniff",
            "X-Frame-Options": "DENY",
            "Cache-Control": "no-store",
        },
    )


def configurar_manejadores_auditoria(
    app: FastAPI,
) -> None:
    """Registrar manejadores de errores de seguridad."""

    app.add_exception_handler(
        RequestValidationError,
        auditar_error_validacion,
    )

    app.add_exception_handler(
        Exception,
        auditar_error_interno,
    )
