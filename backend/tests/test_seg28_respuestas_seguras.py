
"""Pruebas de controles HTTP incorporados en SEG-28."""

import re

import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient

from cafeterias_api.main import app
from cafeterias_api.security.manejadores_auditoria import (
    configurar_manejadores_auditoria,
)
from cafeterias_api.security.respuestas import (
    PersistenciaNoConfigurada,
    configurar_respuestas_seguras,
)


@pytest.mark.parametrize(
    "ruta, codigo",
    [
        ("/health", 200),
        ("/openapi.json", 200),
        ("/docs", 200),
        ("/ruta-inexistente-seg28", 404),
        ("/api/v1/productos?id_campus=invalido", 422),
    ],
)
def test_encabezados_seguridad(
    monkeypatch,
    ruta,
    codigo,
):
    monkeypatch.setenv("CATALOGO_DATA_SOURCE", "demo")

    with TestClient(app) as cliente:
        respuesta = cliente.get(ruta)

    assert respuesta.status_code == codigo

    assert respuesta.headers["x-content-type-options"] == "nosniff"
    assert respuesta.headers["x-frame-options"] == "DENY"


def test_swagger_carga_recursos_locales():
    with TestClient(app) as cliente:
        respuesta = cliente.get("/docs")

    assert respuesta.status_code == 200

    assert "/static/swagger/swagger-ui-bundle.js" in respuesta.text
    assert "/static/swagger/swagger-ui.css" in respuesta.text

    assert "cdn.jsdelivr.net" not in respuesta.text
    assert "unpkg.com" not in respuesta.text


@pytest.mark.parametrize(
    "archivo",
    [
        "swagger-ui-bundle.js",
        "swagger-ui.css",
        "favicon-32x32.png",
    ],
)
def test_recursos_swagger_disponibles(archivo):
    with TestClient(app) as cliente:
        respuesta = cliente.get(
            f"/static/swagger/{archivo}"
        )

    assert respuesta.status_code == 200
    assert respuesta.content


def test_swagger_csp_y_nonce():
    with TestClient(app) as cliente:
        primera = cliente.get("/docs")
        segunda = cliente.get("/docs")

    politica = primera.headers["content-security-policy"]

    assert "default-src 'none'" in politica
    assert "frame-ancestors 'none'" in politica
    assert "object-src 'none'" in politica

    nonce = re.search(
        r"'nonce-([^']+)'",
        politica,
    )

    assert nonce is not None
    assert f'nonce="{nonce.group(1)}"' in primera.text

    assert (
        primera.headers["content-security-policy"]
        != segunda.headers["content-security-policy"]
    )

    assert primera.headers["cache-control"] == "no-store"


def test_persistencia_no_configurada():
    aplicacion = FastAPI()

    configurar_manejadores_auditoria(aplicacion)
    configurar_respuestas_seguras(aplicacion)

    @aplicacion.get("/prueba")
    def prueba():
        raise PersistenciaNoConfigurada(
            "Detalle interno sintetico"
        )

    with TestClient(aplicacion) as cliente:
        respuesta = cliente.get("/prueba")

    assert respuesta.status_code == 503

    assert respuesta.json() == {
        "detail": "Servicio temporalmente no disponible"
    }

    assert "Detalle interno sintetico" not in respuesta.text
    assert respuesta.headers["cache-control"] == "no-store"
    assert respuesta.headers["x-content-type-options"] == "nosniff"


def test_error_inesperado_no_expone_informacion():
    aplicacion = FastAPI()

    configurar_manejadores_auditoria(aplicacion)
    configurar_respuestas_seguras(aplicacion)

    @aplicacion.get("/prueba")
    def prueba():
        raise RuntimeError(
            "Detalle interno sintetico"
        )

    with TestClient(
        aplicacion,
        raise_server_exceptions=False,
    ) as cliente:
        respuesta = cliente.get("/prueba")

    assert respuesta.status_code == 500

    assert respuesta.json() == {
        "detail": "Error interno del servidor"
    }

    assert "Detalle interno sintetico" not in respuesta.text
    assert respuesta.headers["x-content-type-options"] == "nosniff"
    assert respuesta.headers["x-frame-options"] == "DENY"
    assert respuesta.headers["cache-control"] == "no-store"


def test_redoc_desactivado_y_swagger_conservado():
    """La documentacion no utilizada no debe quedar expuesta."""
    with TestClient(app) as cliente:
        redoc = cliente.get("/redoc")
        swagger = cliente.get("/docs")

    assert redoc.status_code == 404
    assert swagger.status_code == 200
