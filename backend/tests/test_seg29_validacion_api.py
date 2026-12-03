
"""Pruebas negativas de entradas HTTP para SEG-29."""

from unittest.mock import MagicMock

import pytest
from fastapi.testclient import TestClient

from cafeterias_api.dependencies import crear_servicio_autenticacion
from cafeterias_api.main import app
from cafeterias_api.services.autenticacion import ServicioAutenticacion

RUTA_LOGIN = "/api/v1/auth/login"
RUTA_PRODUCTOS = "/api/v1/productos"

CORREO = "seg29@example.invalid"
CONTRASENA = "ContrasenaSinteticaSEG29!"


@pytest.fixture
def entorno(monkeypatch):
    """Utilizar la API y servicio real con persistencia simulada."""

    repositorio = MagicMock()

    repositorio.buscar_por_correo.return_value = None

    servicio = ServicioAutenticacion(repositorio)

    monkeypatch.setitem(
        app.dependency_overrides,
        crear_servicio_autenticacion,
        lambda: servicio,
    )

    with TestClient(app) as cliente:
        yield cliente, repositorio


@pytest.mark.parametrize(
    "cambios",
    [
        {"correo": {"$ne": None}},
        {"contrasena": {"$ne": None}},
        {"correo": [CORREO]},
        {"contrasena": [CONTRASENA]},
        {"$where": "true"},
    ],
    ids=[
        "operador-en-correo",
        "operador-en-contrasena",
        "lista-en-correo",
        "lista-en-contrasena",
        "campo-adicional",
    ],
)
def test_rechazar_estructura_login_invalida(
    entorno,
    cambios,
):
    cliente, repositorio = entorno

    datos = {
        "correo": CORREO,
        "contrasena": CONTRASENA,
        **cambios,
    }

    respuesta = cliente.post(
        RUTA_LOGIN,
        json=datos,
    )

    assert respuesta.status_code == 422

    assert "access_token" not in respuesta.json()

    assert CONTRASENA not in respuesta.text

    repositorio.buscar_por_correo.assert_not_called()

    for error in respuesta.json()["detail"]:
        assert "input" not in error
        assert "ctx" not in error


@pytest.mark.parametrize(
    "correo",
    [
        "seg29@example.invalid' OR '1'='1",
        "seg29@example.invalid' --",
    ],
)
def test_entrada_sql_no_autentica_usuario(
    entorno,
    correo,
):
    cliente, repositorio = entorno

    respuesta = cliente.post(
        RUTA_LOGIN,
        json={
            "correo": correo,
            "contrasena": CONTRASENA,
        },
    )

    assert respuesta.status_code == 401

    assert respuesta.json() == {
        "detail": "Credenciales incorrectas"
    }

    assert "access_token" not in respuesta.json()

    repositorio.buscar_por_correo.assert_called_once_with(
        correo.lower()
    )


@pytest.mark.parametrize(
    "ruta, parametros",
    [
        (
            RUTA_PRODUCTOS,
            {"id_campus": "1 OR 1=1"},
        ),
        (
            RUTA_PRODUCTOS,
            {"id_establecimiento": "UUID-invalido'"},
        ),
        (
            RUTA_PRODUCTOS,
            {"id_campus": "1'"},
        ),
        (
            f"{RUTA_PRODUCTOS}/producto-invalido",
            {
                "id_campus": 1,
                "id_establecimiento": 10,
            },
        ),
    ],
    ids=[
        "expresion-en-campus",
        "establecimiento-invalido",
        "comilla-en-campus",
        "producto-invalido",
    ],
)
def test_rechazar_identificadores_invalidos(
    entorno,
    ruta,
    parametros,
):
    cliente, _ = entorno

    respuesta = cliente.get(
        ruta,
        params=parametros,
    )

    assert respuesta.status_code == 422

    assert isinstance(
        respuesta.json()["detail"],
        list,
    )
