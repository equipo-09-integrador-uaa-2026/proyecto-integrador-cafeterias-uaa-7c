
"""Pruebas HTTP del perfil de usuario autenticado."""

from datetime import UTC, datetime, timedelta
from unittest.mock import Mock
from uuid import UUID

import jwt
import pytest
from fastapi.testclient import TestClient

from cafeterias_api.dependencies import crear_servicio_perfil
from cafeterias_api.domain.perfil import PerfilUsuario
from cafeterias_api.main import app
from cafeterias_api.security.tokens import AUDIENCIA, EMISOR
from cafeterias_api.services.perfil import ServicioPerfil

CLAVE = "clave-exclusivamente-de-pruebas-para-perfil-12345678"

USUARIO = UUID("30000000-0000-4000-8000-000000000101")
ESTABLECIMIENTO = UUID("20000000-0000-4000-8000-000000000101")


def cabeceras(
    id_usuario: UUID = USUARIO,
) -> dict[str, str]:
    ahora = datetime.now(UTC)

    token = jwt.encode(
        {
            "sub": str(id_usuario),
            "iss": EMISOR,
            "aud": AUDIENCIA,
            "iat": ahora,
            "exp": ahora + timedelta(minutes=5),
        },
        CLAVE,
        algorithm="HS256",
    )

    return {"Authorization": f"Bearer {token}"}


@pytest.fixture
def entorno(monkeypatch: pytest.MonkeyPatch):
    monkeypatch.setenv("CAFETERIAS_JWT_SECRET", CLAVE)

    repositorio = Mock()
    repositorio.obtener.return_value = PerfilUsuario(
        id_usuario=USUARIO,
        nombre="Gestor DEMO",
        roles=(
            "USUARIO_GENERAL",
            "ADMIN_ESTABLECIMIENTO",
        ),
        establecimientos=(ESTABLECIMIENTO,),
    )

    app.dependency_overrides[crear_servicio_perfil] = (
        lambda: ServicioPerfil(repositorio)
    )

    try:
        yield TestClient(app), repositorio
    finally:
        app.dependency_overrides.pop(
            crear_servicio_perfil,
            None,
        )


def test_perfil_gestor_autenticado(entorno) -> None:
    cliente, repositorio = entorno

    respuesta = cliente.get(
        "/api/v1/auth/me",
        headers=cabeceras(),
    )

    assert respuesta.status_code == 200
    assert respuesta.json() == {
        "id_usuario": str(USUARIO),
        "nombre": "Gestor DEMO",
        "roles": [
            "USUARIO_GENERAL",
            "ADMIN_ESTABLECIMIENTO",
        ],
        "establecimientos": [
            str(ESTABLECIMIENTO),
        ],
    }

    repositorio.obtener.assert_called_once_with(USUARIO)
    assert respuesta.headers["cache-control"] == "no-store"
    assert "password_hash" not in respuesta.json()
    assert "access_token" not in respuesta.json()


def test_perfil_usuario_general(entorno) -> None:
    cliente, repositorio = entorno

    repositorio.obtener.return_value = PerfilUsuario(
        id_usuario=USUARIO,
        nombre="Consumidor DEMO",
        roles=("USUARIO_GENERAL",),
        establecimientos=(),
    )

    respuesta = cliente.get(
        "/api/v1/auth/me",
        headers=cabeceras(),
    )

    assert respuesta.status_code == 200
    assert respuesta.json()["roles"] == ["USUARIO_GENERAL"]
    assert respuesta.json()["establecimientos"] == []


def test_rechazar_sin_token(entorno) -> None:
    cliente, repositorio = entorno

    respuesta = cliente.get("/api/v1/auth/me")

    assert respuesta.status_code == 401
    repositorio.obtener.assert_not_called()


def test_rechazar_token_invalido(entorno) -> None:
    cliente, repositorio = entorno

    respuesta = cliente.get(
        "/api/v1/auth/me",
        headers={"Authorization": "Bearer token-invalido"},
    )

    assert respuesta.status_code == 401
    repositorio.obtener.assert_not_called()


def test_usuario_ya_no_existe(entorno) -> None:
    cliente, repositorio = entorno

    repositorio.obtener.return_value = None

    respuesta = cliente.get(
        "/api/v1/auth/me",
        headers=cabeceras(),
    )

    assert respuesta.status_code == 401


def test_consulta_usa_identidad_del_token(entorno) -> None:
    cliente, repositorio = entorno

    respuesta = cliente.get(
        "/api/v1/auth/me",
        headers=cabeceras(),
    )

    assert respuesta.status_code == 200
    repositorio.obtener.assert_called_once_with(USUARIO)


def test_ruta_publicada_en_openapi(entorno) -> None:
    cliente, _ = entorno

    respuesta = cliente.get("/openapi.json")

    assert respuesta.status_code == 200
    assert "/api/v1/auth/me" in respuesta.json()["paths"]
