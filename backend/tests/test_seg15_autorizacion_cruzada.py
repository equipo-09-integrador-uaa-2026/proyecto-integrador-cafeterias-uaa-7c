
"""Pruebas de autorizacion cruzada SEG-15."""

import json
import logging
from datetime import UTC, datetime, timedelta
from io import BytesIO
from unittest.mock import MagicMock
from uuid import UUID

import jwt
import pytest
from fastapi.testclient import TestClient
from PIL import Image

from cafeterias_api.main import app
from cafeterias_api.security.tokens import (
    ALGORITMO,
    AUDIENCIA,
    EMISOR,
)

CLAVE = "clave-exclusivamente-sintetica-seg15-autorizacion-2026"

RESPONSABLE_A = UUID(int=101)
RESPONSABLE_B = UUID(int=102)
USUARIO_GENERAL = UUID(int=103)
SIN_ASIGNACION = UUID(int=104)
ADMIN_GENERAL = UUID(int=105)

ESTABLECIMIENTO_A = UUID(int=201)
ESTABLECIMIENTO_B = UUID(int=202)
ESTABLECIMIENTO_INACTIVO = UUID(int=203)

PRODUCTO_A = UUID(int=301)
PRODUCTO_B = UUID(int=302)
PRODUCTO_COMPARTIDO = UUID(int=303)
PRODUCTO_NUEVO = UUID(int=304)

CATEGORIA = UUID(int=401)

BASE = "/api/v1/admin"

OPERACIONES = [
    "crear",
    "editar",
    "menu",
    "imagen",
]


def cabeceras(usuario):
    """Generar un JWT sintetico con la identidad indicada."""

    ahora = datetime.now(UTC)

    token = jwt.encode(
        {
            "sub": str(usuario),
            "iss": EMISOR,
            "aud": AUDIENCIA,
            "iat": ahora,
            "exp": ahora + timedelta(minutes=5),
        },
        CLAVE,
        algorithm=ALGORITMO,
    )

    return {
        "Authorization": f"Bearer {token}"
    }


def datos_edicion():
    return {
        "id_categoria": str(CATEGORIA),
        "nombre": "Producto sintetico SEG-15",
        "descripcion": "Validacion de permisos",
        "ingredientes": ["Pan", "Queso"],
        "alergenos": "Leche",
    }


def datos_creacion(establecimiento):
    return {
        **datos_edicion(),
        "id_establecimiento": str(establecimiento),
        "precio_centavos": 3500,
        "disponible": True,
    }


def imagen_sintetica():
    contenido = BytesIO()

    Image.new(
        "RGB",
        (16, 16),
        color="blue",
    ).save(
        contenido,
        format="PNG",
    )

    return contenido.getvalue()


@pytest.fixture
def entorno(monkeypatch, tmp_path):
    """Simular persistencia sin sustituir el servicio real."""

    monkeypatch.setenv(
        "CAFETERIAS_JWT_SECRET",
        CLAVE,
    )

    monkeypatch.setenv(
        "DATABASE_URL_WRITE",
        "postgresql://ejemplo.invalid/db",
    )

    monkeypatch.setenv(
        "CAFETERIAS_UPLOAD_DIR",
        str(tmp_path),
    )

    asignaciones = {
        RESPONSABLE_A: {ESTABLECIMIENTO_A},
        RESPONSABLE_B: {ESTABLECIMIENTO_B},
        USUARIO_GENERAL: set(),
        SIN_ASIGNACION: set(),
    }

    activos = {
        ESTABLECIMIENTO_A,
        ESTABLECIMIENTO_B,
    }

    pertenencias = {
        PRODUCTO_A: {ESTABLECIMIENTO_A},
        PRODUCTO_B: {ESTABLECIMIENTO_B},
        PRODUCTO_COMPARTIDO: {
            ESTABLECIMIENTO_A,
            ESTABLECIMIENTO_B,
        },
    }

    def tiene_permiso(usuario, establecimiento):
        if establecimiento not in activos:
            return False

        if usuario == ADMIN_GENERAL:
            return True

        return establecimiento in asignaciones.get(
            usuario,
            set(),
        )

    def producto_editable(**datos):
        return pertenencias.get(
            datos["id_producto"],
            set(),
        ) == {datos["id_establecimiento"]}

    def menu_editable(**datos):
        return datos["id_establecimiento"] in pertenencias.get(
            datos["id_producto"],
            set(),
        )

    permisos = MagicMock()

    permisos.puede_administrar.side_effect = tiene_permiso

    repositorio = MagicMock()

    repositorio.crear_producto.return_value = PRODUCTO_NUEVO

    repositorio.actualizar_producto.side_effect = (
        producto_editable
    )

    repositorio.actualizar_imagen_producto.side_effect = (
        producto_editable
    )

    repositorio.actualizar_menu.side_effect = (
        menu_editable
    )

    actores = []

    def construir_repositorio(dsn, *, id_usuario):
        actores.append(id_usuario)
        return repositorio

    monkeypatch.setattr(
        "cafeterias_api.dependencies.RepositorioAdministracionPostgres",
        construir_repositorio,
    )

    monkeypatch.setattr(
        "cafeterias_api.dependencies.RepositorioPermisosPostgres",
        lambda dsn: permisos,
    )

    with TestClient(app) as cliente:
        yield {
            "cliente": cliente,
            "repositorio": repositorio,
            "permisos": permisos,
            "asignaciones": asignaciones,
            "actores": actores,
            "directorio": tmp_path,
        }


def solicitar(
    cliente,
    operacion,
    establecimiento,
    producto,
    headers,
):
    """Ejecutar una operacion real del contrato HTTP."""

    ruta = (
        f"{BASE}/establecimientos/{establecimiento}"
        f"/productos/{producto}"
    )

    if operacion == "crear":
        return cliente.post(
            f"{BASE}/productos",
            headers=headers,
            json=datos_creacion(establecimiento),
        )

    if operacion == "editar":
        return cliente.put(
            ruta,
            headers=headers,
            json=datos_edicion(),
        )

    if operacion == "menu":
        return cliente.patch(
            f"{ruta}/menu",
            headers=headers,
            json={
                "precio_centavos": 4200,
                "disponible": False,
            },
        )

    if operacion == "imagen":
        return cliente.post(
            f"{ruta}/imagen",
            headers=headers,
            files={
                "imagen": (
                    "producto.png",
                    imagen_sintetica(),
                    "image/png",
                )
            },
        )

    raise ValueError("Operacion no reconocida")


def comprobar_sin_escrituras(repositorio):
    repositorio.crear_producto.assert_not_called()
    repositorio.actualizar_producto.assert_not_called()
    repositorio.actualizar_menu.assert_not_called()
    repositorio.actualizar_imagen_producto.assert_not_called()


@pytest.mark.parametrize(
    "operacion",
    OPERACIONES,
)
@pytest.mark.parametrize(
    "usuario, establecimiento, producto",
    [
        (
            RESPONSABLE_A,
            ESTABLECIMIENTO_A,
            PRODUCTO_A,
        ),
        (
            RESPONSABLE_B,
            ESTABLECIMIENTO_B,
            PRODUCTO_B,
        ),
        (
            ADMIN_GENERAL,
            ESTABLECIMIENTO_A,
            PRODUCTO_A,
        ),
        (
            ADMIN_GENERAL,
            ESTABLECIMIENTO_B,
            PRODUCTO_B,
        ),
    ],
    ids=[
        "responsable-a-propio",
        "responsable-b-propio",
        "administrador-general-a",
        "administrador-general-b",
    ],
)
def test_operaciones_autorizadas(
    entorno,
    operacion,
    usuario,
    establecimiento,
    producto,
):
    respuesta = solicitar(
        entorno["cliente"],
        operacion,
        establecimiento,
        producto,
        cabeceras(usuario),
    )

    esperado = {
        "crear": 201,
        "editar": 204,
        "menu": 204,
        "imagen": 200,
    }

    assert respuesta.status_code == esperado[operacion]

    entorno["permisos"].puede_administrar.assert_called_once_with(
        usuario,
        establecimiento,
    )

    assert entorno["actores"] == [usuario]

    repositorio = entorno["repositorio"]

    metodos = {
        "crear": repositorio.crear_producto,
        "editar": repositorio.actualizar_producto,
        "menu": repositorio.actualizar_menu,
        "imagen": repositorio.actualizar_imagen_producto,
    }

    metodos[operacion].assert_called_once()

    argumentos = metodos[operacion].call_args.kwargs

    assert argumentos["id_establecimiento"] == establecimiento

    if operacion != "crear":
        assert argumentos["id_producto"] == producto


@pytest.mark.parametrize(
    "operacion",
    OPERACIONES,
)
@pytest.mark.parametrize(
    "usuario, establecimiento, producto",
    [
        (
            RESPONSABLE_A,
            ESTABLECIMIENTO_B,
            PRODUCTO_B,
        ),
        (
            RESPONSABLE_B,
            ESTABLECIMIENTO_A,
            PRODUCTO_A,
        ),
        (
            USUARIO_GENERAL,
            ESTABLECIMIENTO_A,
            PRODUCTO_A,
        ),
        (
            USUARIO_GENERAL,
            ESTABLECIMIENTO_B,
            PRODUCTO_B,
        ),
        (
            SIN_ASIGNACION,
            ESTABLECIMIENTO_A,
            PRODUCTO_A,
        ),
        (
            ADMIN_GENERAL,
            ESTABLECIMIENTO_INACTIVO,
            PRODUCTO_A,
        ),
    ],
    ids=[
        "responsable-a-contra-b",
        "responsable-b-contra-a",
        "usuario-general-a",
        "usuario-general-b",
        "responsable-sin-asignacion",
        "establecimiento-inactivo",
    ],
)
def test_operaciones_denegadas(
    entorno,
    operacion,
    usuario,
    establecimiento,
    producto,
):
    respuesta = solicitar(
        entorno["cliente"],
        operacion,
        establecimiento,
        producto,
        cabeceras(usuario),
    )

    assert respuesta.status_code == 403

    entorno["permisos"].puede_administrar.assert_called_once_with(
        usuario,
        establecimiento,
    )

    comprobar_sin_escrituras(
        entorno["repositorio"]
    )

    assert not list(
        entorno["directorio"].iterdir()
    )


@pytest.mark.parametrize(
    "operacion",
    OPERACIONES,
)
def test_operaciones_sin_jwt(
    entorno,
    operacion,
):
    respuesta = solicitar(
        entorno["cliente"],
        operacion,
        ESTABLECIMIENTO_A,
        PRODUCTO_A,
        {},
    )

    assert respuesta.status_code == 401

    comprobar_sin_escrituras(
        entorno["repositorio"]
    )

    entorno["permisos"].puede_administrar.assert_not_called()


@pytest.mark.parametrize(
    "operacion",
    OPERACIONES,
)
def test_operaciones_con_jwt_invalido(
    entorno,
    operacion,
):
    respuesta = solicitar(
        entorno["cliente"],
        operacion,
        ESTABLECIMIENTO_A,
        PRODUCTO_A,
        {
            "Authorization": "Bearer token-invalido"
        },
    )

    assert respuesta.status_code == 401

    comprobar_sin_escrituras(
        entorno["repositorio"]
    )


@pytest.mark.parametrize(
    "operacion",
    ["editar", "menu", "imagen"],
)
@pytest.mark.parametrize(
    "usuario, establecimiento, producto_ajeno",
    [
        (
            RESPONSABLE_A,
            ESTABLECIMIENTO_A,
            PRODUCTO_B,
        ),
        (
            RESPONSABLE_B,
            ESTABLECIMIENTO_B,
            PRODUCTO_A,
        ),
    ],
)
def test_combinar_establecimiento_propio_con_producto_ajeno(
    entorno,
    operacion,
    usuario,
    establecimiento,
    producto_ajeno,
):
    respuesta = solicitar(
        entorno["cliente"],
        operacion,
        establecimiento,
        producto_ajeno,
        cabeceras(usuario),
    )

    assert respuesta.status_code == 404

    assert not list(
        entorno["directorio"].iterdir()
    )


@pytest.mark.parametrize(
    "operacion",
    ["editar", "imagen"],
)
@pytest.mark.parametrize(
    "usuario",
    [RESPONSABLE_A, ADMIN_GENERAL],
)
def test_proteger_datos_generales_producto_compartido(
    entorno,
    operacion,
    usuario,
):
    respuesta = solicitar(
        entorno["cliente"],
        operacion,
        ESTABLECIMIENTO_A,
        PRODUCTO_COMPARTIDO,
        cabeceras(usuario),
    )

    assert respuesta.status_code == 404

    assert not list(
        entorno["directorio"].iterdir()
    )


@pytest.mark.parametrize(
    "usuario, establecimiento",
    [
        (
            RESPONSABLE_A,
            ESTABLECIMIENTO_A,
        ),
        (
            RESPONSABLE_B,
            ESTABLECIMIENTO_B,
        ),
    ],
)
def test_menu_propio_de_producto_compartido(
    entorno,
    usuario,
    establecimiento,
):
    respuesta = solicitar(
        entorno["cliente"],
        "menu",
        establecimiento,
        PRODUCTO_COMPARTIDO,
        cabeceras(usuario),
    )

    assert respuesta.status_code == 204

    argumentos = (
        entorno["repositorio"]
        .actualizar_menu.call_args.kwargs
    )

    assert argumentos["id_establecimiento"] == establecimiento

    assert argumentos["id_producto"] == PRODUCTO_COMPARTIDO


@pytest.mark.parametrize(
    "operacion",
    OPERACIONES,
)
def test_revocacion_con_jwt_todavia_vigente(
    entorno,
    operacion,
):
    headers = cabeceras(RESPONSABLE_A)

    primera = solicitar(
        entorno["cliente"],
        operacion,
        ESTABLECIMIENTO_A,
        PRODUCTO_A,
        headers,
    )

    assert primera.status_code in (200, 201, 204)

    entorno["repositorio"].reset_mock()

    entorno["asignaciones"][RESPONSABLE_A].clear()

    segunda = solicitar(
        entorno["cliente"],
        operacion,
        ESTABLECIMIENTO_A,
        PRODUCTO_A,
        headers,
    )

    # Se conserva exactamente el mismo JWT.
    assert segunda.status_code == 403

    comprobar_sin_escrituras(
        entorno["repositorio"]
    )


def test_rechazar_identidad_arbitraria_en_solicitud(
    entorno,
):
    datos = datos_creacion(ESTABLECIMIENTO_B)

    datos["id_usuario"] = str(ADMIN_GENERAL)

    respuesta = entorno["cliente"].post(
        f"{BASE}/productos",
        headers=cabeceras(RESPONSABLE_A),
        json=datos,
    )

    assert respuesta.status_code == 422

    comprobar_sin_escrituras(
        entorno["repositorio"]
    )


def test_auditoria_de_autorizacion_cruzada(
    entorno,
    monkeypatch,
    caplog,
):
    logger = logging.getLogger(
        "cafeterias_api.seguridad"
    )

    monkeypatch.setattr(
        logger,
        "propagate",
        False,
    )

    monkeypatch.setattr(
        logger,
        "handlers",
        [caplog.handler],
    )

    caplog.set_level(
        logging.INFO,
        logger=logger.name,
    )

    caplog.clear()

    headers = cabeceras(RESPONSABLE_A)

    respuesta = solicitar(
        entorno["cliente"],
        "menu",
        ESTABLECIMIENTO_B,
        PRODUCTO_B,
        headers,
    )

    assert respuesta.status_code == 403

    registros = [
        json.loads(registro.getMessage())
        for registro in caplog.records
        if registro.name == logger.name
    ]

    assert len(registros) == 1

    evento = registros[0]

    assert evento["evento"] == "acceso_denegado"
    assert evento["resultado"] == "denegado"
    assert evento["operacion"] == "modificar_menu"
    assert evento["codigo_http"] == 403
    assert evento["id_usuario"] == str(RESPONSABLE_A)

    assert CLAVE not in caplog.text
    assert headers["Authorization"] not in caplog.text
