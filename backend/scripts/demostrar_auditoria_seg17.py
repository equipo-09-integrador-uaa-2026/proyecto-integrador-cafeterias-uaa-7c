
"""Demostracion reproducible de auditoria SEG-17."""

from uuid import UUID

from cafeterias_api.security.auditoria import (
    EventoSeguridad,
    OperacionSeguridad,
    ResultadoSeguridad,
    configurar_auditoria,
    registrar_evento,
    registrar_operacion_fallida,
)

USUARIO_DEMO = UUID(
    "30000000-0000-4000-8000-000000000101"
)


def main() -> None:
    """Generar exclusivamente eventos sinteticos."""

    configurar_auditoria()

    registrar_evento(
        EventoSeguridad.LOGIN_EXITOSO,
        ResultadoSeguridad.EXITOSO,
        operacion=OperacionSeguridad.LOGIN,
        id_usuario=USUARIO_DEMO,
        codigo_http=200,
    )

    registrar_evento(
        EventoSeguridad.LOGIN_FALLIDO,
        ResultadoSeguridad.FALLIDO,
        operacion=OperacionSeguridad.LOGIN,
        codigo_http=401,
    )

    registrar_evento(
        EventoSeguridad.AUTENTICACION_RECHAZADA,
        ResultadoSeguridad.DENEGADO,
        operacion=OperacionSeguridad.AUTENTICACION,
        codigo_http=401,
    )

    registrar_evento(
        EventoSeguridad.PRODUCTO_CREADO,
        ResultadoSeguridad.EXITOSO,
        operacion=OperacionSeguridad.CREAR_PRODUCTO,
        id_usuario=USUARIO_DEMO,
        codigo_http=201,
    )

    registrar_evento(
        EventoSeguridad.PRODUCTO_EDITADO,
        ResultadoSeguridad.EXITOSO,
        operacion=OperacionSeguridad.EDITAR_PRODUCTO,
        id_usuario=USUARIO_DEMO,
        codigo_http=204,
    )

    registrar_operacion_fallida(
        OperacionSeguridad.EDITAR_PRODUCTO,
        USUARIO_DEMO,
        403,
    )

    registrar_evento(
        EventoSeguridad.PEDIDO_CREADO,
        ResultadoSeguridad.EXITOSO,
        operacion=OperacionSeguridad.CREAR_PEDIDO,
        id_usuario=USUARIO_DEMO,
        codigo_http=201,
    )

    registrar_evento(
        EventoSeguridad.PREGUNTA_PUBLICADA,
        ResultadoSeguridad.EXITOSO,
        operacion=OperacionSeguridad.PUBLICAR_PREGUNTA,
        id_usuario=USUARIO_DEMO,
        codigo_http=201,
    )

    registrar_evento(
        EventoSeguridad.VALIDACION_RECHAZADA,
        ResultadoSeguridad.FALLIDO,
        operacion=OperacionSeguridad.CREAR_PEDIDO,
        codigo_http=422,
    )

    registrar_evento(
        EventoSeguridad.ERROR_INTERNO,
        ResultadoSeguridad.FALLIDO,
        operacion=OperacionSeguridad.CONSULTAR_PERFIL,
        codigo_http=500,
    )


if __name__ == "__main__":
    main()
