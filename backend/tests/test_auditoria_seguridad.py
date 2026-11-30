
"""Pruebas de auditoria de seguridad SEG-17."""

import json
import logging
from datetime import UTC, datetime, timedelta
from decimal import Decimal
from unittest.mock import Mock
from uuid import UUID

import jwt
import pytest
from fastapi.testclient import TestClient
from pwdlib import PasswordHash

from cafeterias_api.dependencies import (
    crear_servicio_administracion,
    crear_servicio_autenticacion,
    crear_servicio_pedidos,
    crear_servicio_perfil,
    crear_servicio_publicaciones_foro,
)
from cafeterias_api.domain.excepciones import (
    PedidoNoEncontrado,
    PermisoDenegado,
)
from cafeterias_api.domain.foros import PreguntaForo, RespuestaForo
from cafeterias_api.domain.pedidos import PedidoRegistrado
from cafeterias_api.domain.perfil import PerfilUsuario
from cafeterias_api.main import app
from cafeterias_api.security.auditoria import (
    EventoSeguridad,
    OperacionSeguridad,
    ResultadoSeguridad,
    configurar_auditoria,
    registrar_evento,
    registrar_operacion_fallida,
)
from cafeterias_api.security.tokens import AUDIENCIA, EMISOR
from cafeterias_api.services.autenticacion import ServicioAutenticacion

LOGGER = "cafeterias_api.seguridad"

CLAVE = "clave-sintetica-exclusiva-para-pruebas-seg17-123456"
CORREO = "auditoria@example.invalid"
CONTRASENA = "ContrasenaFicticiaSEG17!"
MARCADOR = "MARCADOR_PRIVADO_SEG17"

USUARIO = UUID("30000000-0000-4000-8000-000000000101")
ESTABLECIMIENTO = UUID("20000000-0000-4000-8000-000000000101")
CATEGORIA = UUID("40000000-0000-4000-8000-000000000101")
PRODUCTO = UUID("50000000-0000-4000-8000-000000000101")
PEDIDO = UUID("70000000-0000-4000-8000-000000000101")

FORO = UUID("80000000-0000-4000-8000-000000000101")
PREGUNTA = UUID("90000000-0000-4000-8000-000000000101")
RESPUESTA = UUID("60000000-0000-4000-8000-000000000101")

HASH_PRUEBA = PasswordHash.recommended().hash(CONTRASENA)


def crear_token(
    expirado: bool = False,
) -> str:
    ahora = datetime.now(UTC)

    expiracion = (
        ahora - timedelta(minutes=1)
        if expirado
        else ahora + timedelta(minutes=5)
    )

    return jwt.encode(
        {
            "sub": str(USUARIO),
            "iss": EMISOR,
            "aud": AUDIENCIA,
            "iat": ahora,
            "exp": expiracion,
        },
        CLAVE,
        algorithm="HS256",
    )


def cabeceras() -> dict[str, str]:
    return {
        "Authorization": f"Bearer {crear_token()}"
    }


def datos_producto() -> dict:
    return {
        "id_establecimiento": str(ESTABLECIMIENTO),
        "id_categoria": str(CATEGORIA),
        "nombre": "Molletes DEMO",
        "descripcion": MARCADOR,
        "ingredientes": ["Pan", "Queso"],
        "alergenos": "Leche",
        "precio_centavos": 3550,
        "disponible": True,
    }


def datos_pedido() -> dict:
    return {
        "id_establecimiento": str(ESTABLECIMIENTO),
        "productos": [
            {
                "id_producto": str(PRODUCTO),
                "cantidad": 2,
                "comentario": MARCADOR,
            }
        ],
        "metodo_pago": "EFECTIVO",
    }


@pytest.fixture
def registros(caplog: pytest.LogCaptureFixture):
    """Capturar exclusivamente los eventos de seguridad."""

    logger = logging.getLogger(LOGGER)
    propagacion_original = logger.propagate

    logger.propagate = True
    caplog.set_level(logging.INFO, logger=LOGGER)
    caplog.clear()

    try:
        yield caplog
    finally:
        logger.propagate = propagacion_original


@pytest.fixture
def entorno(monkeypatch: pytest.MonkeyPatch):
    """Preparar la API sin utilizar bases de datos reales."""

    monkeypatch.setenv("CAFETERIAS_JWT_SECRET", CLAVE)

    credenciales = Mock()
    credenciales.buscar_por_correo.return_value = (
        USUARIO,
        HASH_PRUEBA,
    )

    administracion = Mock()
    administracion.registrar_producto.return_value = PRODUCTO

    pedidos = Mock()
    pedidos.registrar.return_value = PedidoRegistrado(
        id_pedido=PEDIDO,
        estado="PENDIENTE",
        total=Decimal("71.00"),
    )

    perfil = Mock()
    perfil.obtener.return_value = PerfilUsuario(
        id_usuario=USUARIO,
        nombre=MARCADOR,
        roles=("USUARIO_GENERAL",),
        establecimientos=(),
    )

    foros = Mock()

    foros.crear_pregunta.return_value = PreguntaForo(
        id_pregunta=PREGUNTA,
        id_foro=FORO,
        id_usuario=USUARIO,
        autor="Usuario DEMO",
        id_campus=1,
        contenido=MARCADOR,
        fecha_creacion=datetime.now(UTC),
    )

    foros.crear_respuesta.return_value = RespuestaForo(
        id_respuesta=RESPUESTA,
        id_pregunta=PREGUNTA,
        id_usuario=USUARIO,
        autor="Gestor DEMO",
        contenido=MARCADOR,
        fecha_creacion=datetime.now(UTC),
    )

    monkeypatch.setitem(
        app.dependency_overrides,
        crear_servicio_autenticacion,
        lambda: ServicioAutenticacion(credenciales),
    )

    monkeypatch.setitem(
        app.dependency_overrides,
        crear_servicio_administracion,
        lambda: administracion,
    )

    monkeypatch.setitem(
        app.dependency_overrides,
        crear_servicio_pedidos,
        lambda: pedidos,
    )

    monkeypatch.setitem(
        app.dependency_overrides,
        crear_servicio_perfil,
        lambda: perfil,
    )

    monkeypatch.setitem(
        app.dependency_overrides,
        crear_servicio_publicaciones_foro,
        lambda: foros,
    )

    with TestClient(
        app,
        raise_server_exceptions=False,
    ) as cliente:
        yield (
            cliente,
            credenciales,
            administracion,
            pedidos,
            perfil,
            foros,
        )


def obtener_eventos(
    registros: pytest.LogCaptureFixture,
) -> list[dict]:
    return [
        json.loads(registro.getMessage())
        for registro in registros.records
        if registro.name == LOGGER
    ]


def comprobar_evento(
    registros: pytest.LogCaptureFixture,
    evento: EventoSeguridad,
    resultado: ResultadoSeguridad,
    operacion: OperacionSeguridad,
    codigo: int,
    usuario: UUID | None = None,
) -> None:
    eventos = obtener_eventos(registros)

    # Una operacion debe producir un unico evento esperado.
    assert len(eventos) == 1

    registro = eventos[0]

    assert registro["evento"] == evento.value
    assert registro["resultado"] == resultado.value
    assert registro["operacion"] == operacion.value
    assert registro["codigo_http"] == codigo

    fecha = datetime.fromisoformat(registro["fecha_utc"])
    assert fecha.utcoffset() == timedelta(0)

    campos = {
        "fecha_utc",
        "evento",
        "resultado",
        "operacion",
        "codigo_http",
    }

    if usuario is None:
        assert "id_usuario" not in registro
    else:
        campos.add("id_usuario")
        assert registro["id_usuario"] == str(usuario)

    assert set(registro) == campos

    mensajes = json.dumps(eventos)

    for dato_privado in (
        CORREO,
        CONTRASENA,
        MARCADOR,
        CLAVE,
        HASH_PRUEBA,
    ):
        assert dato_privado not in mensajes


def test_registro_estructurado_exitoso(registros) -> None:
    registrar_evento(
        EventoSeguridad.LOGIN_EXITOSO,
        ResultadoSeguridad.EXITOSO,
        operacion=OperacionSeguridad.LOGIN,
        id_usuario=USUARIO,
        codigo_http=200,
    )

    comprobar_evento(
        registros,
        EventoSeguridad.LOGIN_EXITOSO,
        ResultadoSeguridad.EXITOSO,
        OperacionSeguridad.LOGIN,
        200,
        USUARIO,
    )

    niveles = [
        registro.levelno
        for registro in registros.records
        if registro.name == LOGGER
    ]

    assert niveles == [logging.INFO]


def test_registro_fallido_nivel_warning(registros) -> None:
    registrar_operacion_fallida(
        OperacionSeguridad.EDITAR_PRODUCTO,
        USUARIO,
        403,
    )

    comprobar_evento(
        registros,
        EventoSeguridad.ACCESO_DENEGADO,
        ResultadoSeguridad.DENEGADO,
        OperacionSeguridad.EDITAR_PRODUCTO,
        403,
        USUARIO,
    )

    niveles = [
        registro.levelno
        for registro in registros.records
        if registro.name == LOGGER
    ]

    assert niveles == [logging.WARNING]


@pytest.mark.parametrize(
    "cambios",
    [
        {"evento": "evento\nfalso"},
        {"resultado": "resultado arbitrario"},
        {"operacion": MARCADOR},
        {"id_usuario": MARCADOR},
        {"codigo_http": "401"},
        {"codigo_http": True},
    ],
)
def test_rechazar_campos_arbitrarios(
    registros,
    cambios,
) -> None:
    argumentos = {
        "evento": EventoSeguridad.LOGIN_EXITOSO,
        "resultado": ResultadoSeguridad.EXITOSO,
        "operacion": OperacionSeguridad.LOGIN,
        "id_usuario": USUARIO,
        "codigo_http": 200,
    }

    argumentos.update(cambios)

    with pytest.raises(TypeError):
        registrar_evento(**argumentos)

    assert obtener_eventos(registros) == []


@pytest.mark.parametrize("codigo", [99, 600])
def test_rechazar_codigo_http_invalido(
    registros,
    codigo,
) -> None:
    with pytest.raises(ValueError):
        registrar_evento(
            EventoSeguridad.OPERACION_FALLIDA,
            ResultadoSeguridad.FALLIDO,
            codigo_http=codigo,
        )

    assert obtener_eventos(registros) == []


def test_configuracion_no_duplica_manejadores() -> None:
    logger = logging.getLogger(LOGGER)

    configurar_auditoria()
    manejadores = list(logger.handlers)

    configurar_auditoria()

    assert manejadores
    assert logger.handlers == manejadores
    assert logger.propagate is False
    assert logger.level == logging.INFO


def test_auditar_login_exitoso(
    entorno,
    registros,
) -> None:
    cliente, *_ = entorno

    respuesta = cliente.post(
        "/api/v1/auth/login",
        json={
            "correo": CORREO,
            "contrasena": CONTRASENA,
        },
    )

    assert respuesta.status_code == 200

    comprobar_evento(
        registros,
        EventoSeguridad.LOGIN_EXITOSO,
        ResultadoSeguridad.EXITOSO,
        OperacionSeguridad.LOGIN,
        200,
        USUARIO,
    )

    token = respuesta.json()["access_token"]

    assert token not in registros.text


@pytest.mark.parametrize(
    "usuario_existe",
    [True, False],
)
def test_auditar_login_fallido(
    entorno,
    registros,
    usuario_existe,
) -> None:
    cliente, credenciales, *_ = entorno

    if not usuario_existe:
        credenciales.buscar_por_correo.return_value = None

    respuesta = cliente.post(
        "/api/v1/auth/login",
        json={
            "correo": CORREO,
            "contrasena": MARCADOR,
        },
    )

    assert respuesta.status_code == 401

    comprobar_evento(
        registros,
        EventoSeguridad.LOGIN_FALLIDO,
        ResultadoSeguridad.FALLIDO,
        OperacionSeguridad.LOGIN,
        401,
    )


@pytest.mark.parametrize(
    "tipo_token",
    ["ausente", "invalido", "expirado"],
)
def test_auditar_autenticacion_rechazada(
    entorno,
    registros,
    tipo_token,
) -> None:
    cliente, *_ = entorno

    headers = {}
    token = None

    if tipo_token == "invalido":
        token = MARCADOR

    elif tipo_token == "expirado":
        token = crear_token(expirado=True)

    if token is not None:
        headers["Authorization"] = f"Bearer {token}"

    respuesta = cliente.get(
        "/api/v1/auth/me",
        headers=headers,
    )

    assert respuesta.status_code == 401

    comprobar_evento(
        registros,
        EventoSeguridad.AUTENTICACION_RECHAZADA,
        ResultadoSeguridad.DENEGADO,
        OperacionSeguridad.AUTENTICACION,
        401,
    )

    if token is not None:
        assert token not in registros.text


def test_auditar_creacion_producto(
    entorno,
    registros,
) -> None:
    cliente, *_ = entorno

    headers = cabeceras()

    respuesta = cliente.post(
        "/api/v1/admin/productos",
        json=datos_producto(),
        headers=headers,
    )

    assert respuesta.status_code == 201

    comprobar_evento(
        registros,
        EventoSeguridad.PRODUCTO_CREADO,
        ResultadoSeguridad.EXITOSO,
        OperacionSeguridad.CREAR_PRODUCTO,
        201,
        USUARIO,
    )

    assert headers["Authorization"] not in registros.text
    assert headers["Authorization"].split()[1] not in registros.text


def test_auditar_acceso_denegado(
    entorno,
    registros,
) -> None:
    cliente, _, administracion, *_ = entorno

    administracion.registrar_producto.side_effect = (
        PermisoDenegado()
    )

    respuesta = cliente.post(
        "/api/v1/admin/productos",
        json=datos_producto(),
        headers=cabeceras(),
    )

    assert respuesta.status_code == 403

    comprobar_evento(
        registros,
        EventoSeguridad.ACCESO_DENEGADO,
        ResultadoSeguridad.DENEGADO,
        OperacionSeguridad.CREAR_PRODUCTO,
        403,
        USUARIO,
    )


def test_auditar_creacion_pedido(
    entorno,
    registros,
) -> None:
    cliente, *_ = entorno

    respuesta = cliente.post(
        "/api/v1/pedidos",
        json=datos_pedido(),
        headers=cabeceras(),
    )

    assert respuesta.status_code == 201

    comprobar_evento(
        registros,
        EventoSeguridad.PEDIDO_CREADO,
        ResultadoSeguridad.EXITOSO,
        OperacionSeguridad.CREAR_PEDIDO,
        201,
        USUARIO,
    )


def test_auditar_consulta_perfil(
    entorno,
    registros,
) -> None:
    cliente, *_ = entorno

    respuesta = cliente.get(
        "/api/v1/auth/me",
        headers=cabeceras(),
    )

    assert respuesta.status_code == 200

    comprobar_evento(
        registros,
        EventoSeguridad.PERFIL_CONSULTADO,
        ResultadoSeguridad.EXITOSO,
        OperacionSeguridad.CONSULTAR_PERFIL,
        200,
        USUARIO,
    )


def test_auditar_pedido_no_encontrado(
    entorno,
    registros,
) -> None:
    cliente, _, _, pedidos, *_ = entorno

    pedidos.obtener_propio.side_effect = PedidoNoEncontrado()

    respuesta = cliente.get(
        f"/api/v1/pedidos/{PEDIDO}",
        headers=cabeceras(),
    )

    assert respuesta.status_code == 404

    comprobar_evento(
        registros,
        EventoSeguridad.OPERACION_FALLIDA,
        ResultadoSeguridad.FALLIDO,
        OperacionSeguridad.CONSULTAR_DETALLE_PEDIDO,
        404,
        USUARIO,
    )


def test_auditar_publicacion_pregunta(
    entorno,
    registros,
) -> None:
    cliente, *_ = entorno

    respuesta = cliente.post(
        f"/api/v1/foros/{FORO}/preguntas",
        json={
            "contenido": MARCADOR,
            "id_campus": 1,
        },
        headers=cabeceras(),
    )

    assert respuesta.status_code == 201

    comprobar_evento(
        registros,
        EventoSeguridad.PREGUNTA_PUBLICADA,
        ResultadoSeguridad.EXITOSO,
        OperacionSeguridad.PUBLICAR_PREGUNTA,
        201,
        USUARIO,
    )


def test_auditar_publicacion_respuesta(
    entorno,
    registros,
) -> None:
    cliente, *_ = entorno

    respuesta = cliente.post(
        f"/api/v1/preguntas/{PREGUNTA}/respuestas",
        json={"contenido": MARCADOR},
        headers=cabeceras(),
    )

    assert respuesta.status_code == 201

    comprobar_evento(
        registros,
        EventoSeguridad.RESPUESTA_PUBLICADA,
        ResultadoSeguridad.EXITOSO,
        OperacionSeguridad.PUBLICAR_RESPUESTA,
        201,
        USUARIO,
    )


def test_auditar_validacion_rechazada(
    entorno,
    registros,
) -> None:
    cliente, *_ = entorno

    respuesta = cliente.post(
        "/api/v1/auth/login",
        json={
            "correo": CORREO,
            "campo_no_permitido": MARCADOR,
        },
    )

    assert respuesta.status_code == 422

    comprobar_evento(
        registros,
        EventoSeguridad.VALIDACION_RECHAZADA,
        ResultadoSeguridad.FALLIDO,
        OperacionSeguridad.LOGIN,
        422,
    )


def test_auditar_error_interno(
    entorno,
    registros,
) -> None:
    cliente, credenciales, *_ = entorno

    credenciales.buscar_por_correo.side_effect = (
        RuntimeError(MARCADOR)
    )

    respuesta = cliente.post(
        "/api/v1/auth/login",
        json={
            "correo": CORREO,
            "contrasena": CONTRASENA,
        },
    )

    assert respuesta.status_code == 500

    assert respuesta.json() == {
        "detail": "Error interno del servidor"
    }

    assert MARCADOR not in respuesta.text

    comprobar_evento(
        registros,
        EventoSeguridad.ERROR_INTERNO,
        ResultadoSeguridad.FALLIDO,
        OperacionSeguridad.LOGIN,
        500,
    )


def test_consulta_publica_no_genera_auditoria(
    entorno,
    registros,
) -> None:
    cliente, *_ = entorno

    respuesta = cliente.get("/health")

    assert respuesta.status_code == 200
    assert obtener_eventos(registros) == []


def test_auditar_operacion_no_autenticada(
    registros,
) -> None:
    registrar_operacion_fallida(
        OperacionSeguridad.CONSULTAR_PERFIL,
        USUARIO,
        401,
    )

    comprobar_evento(
        registros,
        EventoSeguridad.AUTENTICACION_RECHAZADA,
        ResultadoSeguridad.DENEGADO,
        OperacionSeguridad.CONSULTAR_PERFIL,
        401,
    )


def test_configuracion_crea_manejador(
    monkeypatch,
    capsys,
) -> None:
    logger = logging.getLogger(LOGGER)

    monkeypatch.setattr(logger, "handlers", [])
    monkeypatch.setattr(logger, "propagate", True)

    configurar_auditoria()

    assert len(logger.handlers) == 1
    assert logger.propagate is False

    registrar_evento(
        EventoSeguridad.LOGIN_EXITOSO,
        ResultadoSeguridad.EXITOSO,
        operacion=OperacionSeguridad.LOGIN,
        codigo_http=200,
    )

    salida = capsys.readouterr().err
    lineas = salida.strip().splitlines()

    assert len(lineas) == 1

    registro = json.loads(lineas[0])

    assert registro["evento"] == "login_exitoso"
    assert registro["codigo_http"] == 200


def test_auditar_edicion_producto(
    entorno,
    registros,
) -> None:
    cliente, _, administracion, *_ = entorno

    datos = {
        "id_categoria": str(CATEGORIA),
        "nombre": "Producto editado DEMO",
        "descripcion": MARCADOR,
        "ingredientes": ["Pan", "Queso"],
        "alergenos": "Leche",
    }

    respuesta = cliente.put(
        f"/api/v1/admin/establecimientos/{ESTABLECIMIENTO}"
        f"/productos/{PRODUCTO}",
        json=datos,
        headers=cabeceras(),
    )

    assert respuesta.status_code == 204

    administracion.editar_producto.assert_called_once()

    comprobar_evento(
        registros,
        EventoSeguridad.PRODUCTO_EDITADO,
        ResultadoSeguridad.EXITOSO,
        OperacionSeguridad.EDITAR_PRODUCTO,
        204,
        USUARIO,
    )


def test_auditar_modificacion_menu(
    entorno,
    registros,
) -> None:
    cliente, _, administracion, *_ = entorno

    respuesta = cliente.patch(
        f"/api/v1/admin/establecimientos/{ESTABLECIMIENTO}"
        f"/productos/{PRODUCTO}/menu",
        json={
            "precio_centavos": 4500,
            "disponible": True,
        },
        headers=cabeceras(),
    )

    assert respuesta.status_code == 204

    administracion.modificar_menu.assert_called_once()

    comprobar_evento(
        registros,
        EventoSeguridad.MENU_MODIFICADO,
        ResultadoSeguridad.EXITOSO,
        OperacionSeguridad.MODIFICAR_MENU,
        204,
        USUARIO,
    )


def test_auditar_historial_pedidos(
    entorno,
    registros,
) -> None:
    cliente, _, _, pedidos, *_ = entorno

    pedidos.listar_propios.return_value = []

    respuesta = cliente.get(
        "/api/v1/pedidos/mios",
        headers=cabeceras(),
    )

    assert respuesta.status_code == 200
    assert respuesta.json() == []

    pedidos.listar_propios.assert_called_once_with(
        USUARIO
    )

    comprobar_evento(
        registros,
        EventoSeguridad.HISTORIAL_PEDIDOS_CONSULTADO,
        ResultadoSeguridad.EXITOSO,
        OperacionSeguridad.CONSULTAR_HISTORIAL_PEDIDOS,
        200,
        USUARIO,
    )


def test_auditar_perfil_inexistente(
    entorno,
    registros,
) -> None:
    cliente, _, _, _, perfil, _ = entorno

    perfil.obtener.return_value = None

    respuesta = cliente.get(
        "/api/v1/auth/me",
        headers=cabeceras(),
    )

    assert respuesta.status_code == 401

    comprobar_evento(
        registros,
        EventoSeguridad.AUTENTICACION_RECHAZADA,
        ResultadoSeguridad.DENEGADO,
        OperacionSeguridad.CONSULTAR_PERFIL,
        401,
    )


def test_auditar_respuesta_foro_denegada(
    entorno,
    registros,
) -> None:
    cliente, _, _, _, _, foros = entorno

    foros.crear_respuesta.side_effect = PermisoDenegado()

    respuesta = cliente.post(
        f"/api/v1/preguntas/{PREGUNTA}/respuestas",
        json={"contenido": MARCADOR},
        headers=cabeceras(),
    )

    assert respuesta.status_code == 403

    comprobar_evento(
        registros,
        EventoSeguridad.ACCESO_DENEGADO,
        ResultadoSeguridad.DENEGADO,
        OperacionSeguridad.PUBLICAR_RESPUESTA,
        403,
        USUARIO,
    )
