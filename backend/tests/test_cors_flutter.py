
"""Pruebas de CORS para Flutter web."""

import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient

from cafeterias_api.security.cors import (
    configurar_cors,
    obtener_origenes_cors,
)


@pytest.fixture
def cliente(
    monkeypatch: pytest.MonkeyPatch,
) -> TestClient:
    monkeypatch.setenv(
        "CAFETERIAS_CORS_ORIGINS",
        "http://localhost:8080",
    )

    aplicacion = FastAPI()

    @aplicacion.get("/prueba")
    def prueba() -> dict:
        return {"ok": True}

    configurar_cors(aplicacion)
    return TestClient(aplicacion)


def test_origen_flutter_permitido(cliente: TestClient) -> None:
    respuesta = cliente.get(
        "/prueba",
        headers={"Origin": "http://localhost:8080"},
    )

    assert respuesta.status_code == 200
    assert (
        respuesta.headers["access-control-allow-origin"]
        == "http://localhost:8080"
    )


def test_preflight_autorizacion_permitida(
    cliente: TestClient,
) -> None:
    respuesta = cliente.options(
        "/prueba",
        headers={
            "Origin": "http://localhost:8080",
            "Access-Control-Request-Method": "GET",
            "Access-Control-Request-Headers": "authorization",
        },
    )

    assert respuesta.status_code == 200
    assert (
        respuesta.headers["access-control-allow-origin"]
        == "http://localhost:8080"
    )


def test_origen_desconocido_rechazado(
    cliente: TestClient,
) -> None:
    respuesta = cliente.options(
        "/prueba",
        headers={
            "Origin": "https://sitio-no-autorizado.example",
            "Access-Control-Request-Method": "GET",
        },
    )

    assert respuesta.status_code == 400
    assert "access-control-allow-origin" not in respuesta.headers


def test_rechazar_cors_global(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setenv(
        "CAFETERIAS_CORS_ORIGINS",
        "*",
    )

    with pytest.raises(ValueError, match="explicitos"):
        obtener_origenes_cors()
