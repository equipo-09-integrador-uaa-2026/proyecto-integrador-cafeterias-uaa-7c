
"""Pruebas de verificacion de identidad mediante JWT."""

from datetime import UTC, datetime, timedelta
from typing import Annotated
from uuid import UUID

import jwt
import pytest
from fastapi import Depends, FastAPI
from fastapi.testclient import TestClient

from cafeterias_api.security.tokens import (
    AUDIENCIA,
    EMISOR,
    obtener_usuario_autenticado,
)

CLAVE_PRUEBA = "clave-sintetica-exclusiva-para-pruebas-unitarias-123456"
USUARIO = UUID("30000000-0000-4000-8000-000000000101")

app = FastAPI()


@app.get("/recurso-protegido-prueba")
def recurso_protegido(
    id_usuario: Annotated[
        UUID,
        Depends(obtener_usuario_autenticado),
    ],
) -> dict[str, str]:
    return {"id_usuario": str(id_usuario)}


cliente = TestClient(app)


@pytest.fixture(autouse=True)
def configurar_clave_prueba(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setenv(
        "CAFETERIAS_JWT_SECRET",
        CLAVE_PRUEBA,
    )


def crear_token(**cambios: object) -> str:
    ahora = datetime.now(UTC)

    datos = {
        "sub": str(USUARIO),
        "iss": EMISOR,
        "aud": AUDIENCIA,
        "iat": ahora,
        "exp": ahora + timedelta(minutes=5),
    }

    datos.update(cambios)

    return jwt.encode(
        datos,
        CLAVE_PRUEBA,
        algorithm="HS256",
    )


def consultar(token: str) -> int:
    respuesta = cliente.get(
        "/recurso-protegido-prueba",
        headers={"Authorization": f"Bearer {token}"},
    )
    return respuesta.status_code


def test_token_valido_identifica_usuario() -> None:
    respuesta = cliente.get(
        "/recurso-protegido-prueba",
        headers={
            "Authorization": f"Bearer {crear_token()}"
        },
    )

    assert respuesta.status_code == 200
    assert respuesta.json() == {
        "id_usuario": str(USUARIO)
    }


def test_rechazar_peticion_sin_token() -> None:
    respuesta = cliente.get(
        "/recurso-protegido-prueba"
    )

    assert respuesta.status_code == 401
    assert respuesta.headers["www-authenticate"] == "Bearer"


def test_rechazar_token_modificado() -> None:
    token = crear_token()
    token_modificado = token + "alterado"

    assert consultar(token_modificado) == 401


def test_rechazar_token_expirado() -> None:
    token = crear_token(
        exp=datetime.now(UTC)
        - timedelta(minutes=1)
    )

    assert consultar(token) == 401


def test_rechazar_uuid_invalido() -> None:
    token = crear_token(sub="usuario-no-es-uuid")

    assert consultar(token) == 401


@pytest.mark.parametrize(
    "cambios",
    [
        {"iss": "otro-emisor"},
        {"aud": "otra-aplicacion"},
    ],
)
def test_rechazar_emisor_o_audiencia(
    cambios: dict[str, str],
) -> None:
    token = crear_token(**cambios)

    assert consultar(token) == 401


def test_falta_clave_jwt(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.delenv(
        "CAFETERIAS_JWT_SECRET",
        raising=False,
    )

    with pytest.raises(
        RuntimeError,
        match="CAFETERIAS_JWT_SECRET",
    ):
        consultar(crear_token())
