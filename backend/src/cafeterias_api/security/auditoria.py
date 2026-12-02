
"""Registro estructurado de eventos de seguridad de la API."""

import json
import logging
from datetime import UTC, datetime
from enum import StrEnum
from uuid import UUID

logger = logging.getLogger("cafeterias_api.seguridad")


class EventoSeguridad(StrEnum):
    """Eventos permitidos en la bitacora de seguridad."""

    LOGIN_EXITOSO = "login_exitoso"
    LOGIN_FALLIDO = "login_fallido"
    AUTENTICACION_RECHAZADA = "autenticacion_rechazada"
    ACCESO_DENEGADO = "acceso_denegado"
    PRODUCTO_CREADO = "producto_creado"
    PRODUCTO_EDITADO = "producto_editado"
    MENU_MODIFICADO = "menu_modificado"
    PEDIDO_CREADO = "pedido_creado"
    ESTADO_PEDIDO_MODIFICADO = "estado_pedido_modificado"
    OPERACION_FALLIDA = "operacion_fallida"
    PREGUNTA_PUBLICADA = "pregunta_publicada"
    RESPUESTA_PUBLICADA = "respuesta_publicada"
    VALIDACION_RECHAZADA = "validacion_rechazada"
    ERROR_INTERNO = "error_interno"
    PERFIL_CONSULTADO = "perfil_consultado"
    HISTORIAL_PEDIDOS_CONSULTADO = "historial_pedidos_consultado"
    DETALLE_PEDIDO_CONSULTADO = "detalle_pedido_consultado"
    RESPONSABLE_ASIGNADO = "responsable_asignado"
    RESPONSABLE_REVOCADO = "responsable_revocado"
    IMAGEN_PRODUCTO_ACTUALIZADA = "imagen_producto_actualizada"
    LIMITE_LOGIN_EXCEDIDO = "limite_login_excedido"


class ResultadoSeguridad(StrEnum):
    """Resultados permitidos para los eventos."""

    EXITOSO = "exitoso"
    FALLIDO = "fallido"
    DENEGADO = "denegado"


class OperacionSeguridad(StrEnum):
    """Operaciones de la API sujetas a auditoria."""

    LOGIN = "login"
    AUTENTICACION = "autenticacion"
    CREAR_PRODUCTO = "crear_producto"
    EDITAR_PRODUCTO = "editar_producto"
    MODIFICAR_MENU = "modificar_menu"
    CREAR_PEDIDO = "crear_pedido"
    MODIFICAR_ESTADO_PEDIDO = "modificar_estado_pedido"
    PUBLICAR_PREGUNTA = "publicar_pregunta"
    PUBLICAR_RESPUESTA = "publicar_respuesta"
    CONSULTAR_PERFIL = "consultar_perfil"
    CONSULTAR_HISTORIAL_PEDIDOS = "consultar_historial_pedidos"
    CONSULTAR_DETALLE_PEDIDO = "consultar_detalle_pedido"
    BUSCAR_USUARIO_ADMIN = "buscar_usuario_admin"
    LISTAR_RESPONSABLES = "listar_responsables"
    ASIGNAR_RESPONSABLE = "asignar_responsable"
    REVOCAR_RESPONSABLE = "revocar_responsable"
    SUBIR_IMAGEN_PRODUCTO = "subir_imagen_producto"


def registrar_evento(
    evento: EventoSeguridad,
    resultado: ResultadoSeguridad,
    *,
    operacion: OperacionSeguridad | None = None,
    id_usuario: UUID | None = None,
    codigo_http: int | None = None,
) -> None:
    """Registrar un evento sin incluir credenciales ni datos sensibles."""

    if not isinstance(evento, EventoSeguridad):
        raise TypeError("Evento de seguridad no permitido")

    if not isinstance(resultado, ResultadoSeguridad):
        raise TypeError("Resultado de seguridad no permitido")

    if operacion is not None and not isinstance(
        operacion, OperacionSeguridad
    ):
        raise TypeError("Operacion de seguridad no permitida")

    if id_usuario is not None and not isinstance(id_usuario, UUID):
        raise TypeError("El identificador debe ser un UUID")

    if codigo_http is not None:
        if type(codigo_http) is not int:
            raise TypeError("El codigo HTTP debe ser un entero")

        if not 100 <= codigo_http <= 599:
            raise ValueError("Codigo HTTP no valido")

    registro = {
        "fecha_utc": datetime.now(UTC).isoformat(),
        "evento": evento.value,
        "resultado": resultado.value,
    }

    if operacion is not None:
        registro["operacion"] = operacion.value

    if id_usuario is not None:
        registro["id_usuario"] = str(id_usuario)

    if codigo_http is not None:
        registro["codigo_http"] = codigo_http

    mensaje = json.dumps(
        registro,
        ensure_ascii=True,
        separators=(",", ":"),
    )

    if resultado == ResultadoSeguridad.EXITOSO:
        logger.info(mensaje)
    else:
        logger.warning(mensaje)


def configurar_auditoria() -> None:
    """Configurar la salida de eventos de seguridad en consola."""

    logger.setLevel(logging.INFO)

    if not logger.handlers:
        handler = logging.StreamHandler()
        handler.setLevel(logging.INFO)
        handler.setFormatter(logging.Formatter("%(message)s"))

        logger.addHandler(handler)

    logger.propagate = False

def registrar_operacion_fallida(
    operacion: OperacionSeguridad,
    id_usuario: UUID | None,
    codigo_http: int,
) -> None:
    """Auditar operaciones fallidas y accesos denegados."""

    if codigo_http == 401:
        evento = EventoSeguridad.AUTENTICACION_RECHAZADA
        resultado = ResultadoSeguridad.DENEGADO
        id_usuario = None

    elif codigo_http == 403:
        evento = EventoSeguridad.ACCESO_DENEGADO
        resultado = ResultadoSeguridad.DENEGADO

    else:
        evento = EventoSeguridad.OPERACION_FALLIDA
        resultado = ResultadoSeguridad.FALLIDO

    registrar_evento(
        evento,
        resultado,
        operacion=operacion,
        id_usuario=id_usuario,
        codigo_http=codigo_http,
    )
