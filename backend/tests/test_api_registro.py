
"""Pruebas HTTP del registro publico de usuarios."""

from unittest.mock import Mock
from uuid import UUID

import pytest
from fastapi.testclient import TestClient
from psycopg.errors import UniqueViolation
from pwdlib import PasswordHash

from cafeterias_api.dependencies import crear_servicio_registro
from cafeterias_api.main import app
from cafeterias_api.services.registro import ServicioRegistro

USUARIO = UUID("30000000-0000-4000-8000-000000000999")
CONTRASENA = "ContrasenaSegura123!"

RUTA = "/api/v1/auth/registro"


@pytest.fixture
def entorno():
    """Sustituir PostgreSQL por un repositorio simulado."""

    repositorio = Mock()
    repositorio.crear_usuario.return_value = USUARIO

    app.dependency_overrides[crear_servicio_registro] = (
        lambda: ServicioRegistro(repositorio)
    )

    try:
        yield TestClient(app), repositorio
    finally:
        app.dependency_overrides.pop(
            crear_servicio_registro,
            None,
        )


def datos_validos() -> dict:
    return {
        "nombre": "Usuario DEMO",
        "correo": "usuario@example.invalid",
        "contrasena": CONTRASENA,
        "id_campus_origen": 1,
    }


def test_registro_correcto(entorno):
    cliente, repositorio = entorno

    datos = datos_validos()
    datos["nombre"] = "  Usuario   DEMO  "
    datos["correo"] = " USUARIO@EXAMPLE.INVALID "

    respuesta = cliente.post(RUTA, json=datos)

    assert respuesta.status_code == 201
    assert respuesta.json() == {
        "id_usuario": str(USUARIO),
        "nombre": "Usuario DEMO",
        "correo": "usuario@example.invalid",
    }

    assert respuesta.headers["cache-control"] == "no-store"

    argumentos = repositorio.crear_usuario.call_args.kwargs

    assert argumentos["nombre"] == "Usuario DEMO"
    assert argumentos["correo"] == "usuario@example.invalid"
    assert argumentos["id_campus_origen"] == 1

    # PostgreSQL recibira un hash, no la contrasena original.
    assert argumentos["password_hash"] != CONTRASENA
    assert argumentos["password_hash"].startswith("$argon2id$")

    assert PasswordHash.recommended().verify(
        CONTRASENA,
        argumentos["password_hash"],
    )

    assert "contrasena" not in respuesta.json()
    assert "password_hash" not in respuesta.json()
    assert "roles" not in respuesta.json()


def test_registro_sin_campus(entorno):
    cliente, repositorio = entorno

    datos = datos_validos()
    datos.pop("id_campus_origen")

    respuesta = cliente.post(RUTA, json=datos)

    assert respuesta.status_code == 201

    argumentos = repositorio.crear_usuario.call_args.kwargs
    assert argumentos["id_campus_origen"] is None


def test_correo_duplicado(entorno):
    cliente, repositorio = entorno

    repositorio.crear_usuario.side_effect = UniqueViolation(
        "Detalle privado de PostgreSQL"
    )

    respuesta = cliente.post(RUTA, json=datos_validos())

    assert respuesta.status_code == 409
    assert respuesta.json()["detail"] == (
        "El correo ya esta registrado"
    )

    assert "Detalle privado" not in respuesta.text


@pytest.mark.parametrize(
    "campo, valor",
    [
        ("nombre", "   "),
        ("correo", "correo-invalido"),
        ("contrasena", "123"),
        ("contrasena", "x" * 129),
        ("id_campus_origen", -1),
        ("id_campus_origen", True),
    ],
)
def test_rechazar_datos_invalidos(
    entorno,
    campo,
    valor,
):
    cliente, repositorio = entorno

    datos = datos_validos()
    datos[campo] = valor

    respuesta = cliente.post(RUTA, json=datos)

    assert respuesta.status_code == 422
    repositorio.crear_usuario.assert_not_called()


@pytest.mark.parametrize(
    "campo, valor",
    [
        ("id_rol", 3),
        ("roles", ["ADMIN_GENERAL"]),
        ("id_usuario", str(USUARIO)),
        ("password_hash", "hash-falso"),
    ],
)
def test_rechazar_campos_privilegiados(
    entorno,
    campo,
    valor,
):
    cliente, repositorio = entorno

    datos = datos_validos()
    datos[campo] = valor

    respuesta = cliente.post(RUTA, json=datos)

    assert respuesta.status_code == 422
    repositorio.crear_usuario.assert_not_called()


def test_error_validacion_no_expone_contrasena(entorno):
    cliente, repositorio = entorno

    datos = datos_validos()
    datos["contrasena"] = "ContrasenaSegura123!\x00"

    respuesta = cliente.post(RUTA, json=datos)

    assert respuesta.status_code == 422

    for error in respuesta.json()["detail"]:
        assert "input" not in error
        assert "ctx" not in error

    repositorio.crear_usuario.assert_not_called()


def test_endpoint_publicado_en_openapi(entorno):
    cliente, _ = entorno

    respuesta = cliente.get("/openapi.json")

    assert respuesta.status_code == 200
    assert "post" in respuesta.json()["paths"][RUTA]
