
"""Pruebas de login con credenciales y JWT."""

from unittest.mock import Mock
from uuid import UUID

import jwt
import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient
from pwdlib import PasswordHash

from cafeterias_api.dependencies import crear_servicio_autenticacion
from cafeterias_api.routers.autenticacion import router
from cafeterias_api.security.tokens import AUDIENCIA, EMISOR
from cafeterias_api.services.autenticacion import ServicioAutenticacion

CLAVE = "clave-unicamente-de-pruebas-para-el-issue-64-123456"
CONTRASENA = "ContrasenaDemoSegura123!"
USUARIO = UUID("30000000-0000-4000-8000-000000000101")

HASH_VALIDO = PasswordHash.recommended().hash(CONTRASENA)


@pytest.fixture
def entorno(
    monkeypatch: pytest.MonkeyPatch,
) -> tuple[TestClient, Mock]:
    monkeypatch.setenv("CAFETERIAS_JWT_SECRET", CLAVE)

    repositorio = Mock()
    repositorio.buscar_por_correo.return_value = (
        USUARIO,
        HASH_VALIDO,
    )

    aplicacion = FastAPI()
    aplicacion.include_router(router)

    aplicacion.dependency_overrides[
        crear_servicio_autenticacion
    ] = lambda: ServicioAutenticacion(repositorio)

    return TestClient(aplicacion), repositorio


def test_login_correcto_devuelve_jwt(
    entorno: tuple[TestClient, Mock],
) -> None:
    cliente, repositorio = entorno

    respuesta = cliente.post(
        "/api/v1/auth/login",
        json={
            "correo": "  GESTOR.DEMO@EXAMPLE.INVALID  ",
            "contrasena": CONTRASENA,
        },
    )

    assert respuesta.status_code == 200
    assert respuesta.json()["token_type"] == "bearer"
    assert respuesta.json()["expires_in"] == 1800

    token = respuesta.json()["access_token"]

    datos = jwt.decode(
        token,
        CLAVE,
        algorithms=["HS256"],
        audience=AUDIENCIA,
        issuer=EMISOR,
    )

    assert datos["sub"] == str(USUARIO)
    assert respuesta.headers["cache-control"] == "no-store"

    repositorio.buscar_por_correo.assert_called_once_with(
        "gestor.demo@example.invalid"
    )


def test_contrasena_incorrecta(
    entorno: tuple[TestClient, Mock],
) -> None:
    cliente, _ = entorno

    respuesta = cliente.post(
        "/api/v1/auth/login",
        json={
            "correo": "gestor.demo@example.invalid",
            "contrasena": "incorrecta",
        },
    )

    assert respuesta.status_code == 401
    assert "access_token" not in respuesta.json()


def test_usuario_inexistente(
    entorno: tuple[TestClient, Mock],
) -> None:
    cliente, repositorio = entorno
    repositorio.buscar_por_correo.return_value = None

    respuesta = cliente.post(
        "/api/v1/auth/login",
        json={
            "correo": "desconocido@example.invalid",
            "contrasena": CONTRASENA,
        },
    )

    assert respuesta.status_code == 401


def test_hash_de_demostracion_no_permite_login(
    entorno: tuple[TestClient, Mock],
) -> None:
    cliente, repositorio = entorno

    repositorio.buscar_por_correo.return_value = (
        USUARIO,
        "!LOGIN_DESHABILITADO_DEMO",
    )

    respuesta = cliente.post(
        "/api/v1/auth/login",
        json={
            "correo": "gestor.demo@example.invalid",
            "contrasena": CONTRASENA,
        },
    )

    assert respuesta.status_code == 401


def test_faltan_credenciales(
    entorno: tuple[TestClient, Mock],
) -> None:
    cliente, _ = entorno

    respuesta = cliente.post(
        "/api/v1/auth/login",
        json={"correo": "gestor.demo@example.invalid"},
    )

    assert respuesta.status_code == 422


def test_campos_extra_no_permitidos(
    entorno: tuple[TestClient, Mock],
) -> None:
    cliente, _ = entorno

    respuesta = cliente.post(
        "/api/v1/auth/login",
        json={
            "correo": "gestor.demo@example.invalid",
            "contrasena": CONTRASENA,
            "id_usuario": str(USUARIO),
        },
    )

    assert respuesta.status_code == 422
