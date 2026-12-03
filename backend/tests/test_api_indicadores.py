"""Pruebas de contrato HTTP sin acceder a PostgreSQL real."""

from datetime import UTC, datetime, timedelta
from unittest.mock import Mock
from uuid import UUID

import jwt
import pytest
from fastapi.testclient import TestClient
from psycopg import OperationalError

from cafeterias_api.dependencies import crear_servicio_indicadores
from cafeterias_api.domain.excepciones import PermisoDenegado
from cafeterias_api.main import app
from cafeterias_api.security.tokens import AUDIENCIA, EMISOR
from cafeterias_api.services.indicadores import ServicioIndicadores

ACTOR = UUID("30000000-0000-4000-8000-000000000101")
ESTABLECIMIENTO = UUID("20000000-0000-4000-8000-000000000101")
PRODUCTO = UUID("50000000-0000-4000-8000-000000000101")
CLAVE = "clave-sintetica-fl14-solo-para-pruebas-123456789012345"
RUTA = f"/api/v1/admin/establecimientos/{ESTABLECIMIENTO}/indicadores"


def token() -> str:
    ahora = datetime.now(UTC)
    return jwt.encode(
        {
            "sub": str(ACTOR),
            "iss": EMISOR,
            "aud": AUDIENCIA,
            "iat": ahora,
            "exp": ahora + timedelta(minutes=5),
        },
        CLAVE,
        algorithm="HS256",
    )


@pytest.fixture
def entorno(monkeypatch):
    monkeypatch.setenv("CAFETERIAS_JWT_SECRET", CLAVE)
    servicio = Mock(spec=ServicioIndicadores)
    servicio.obtener.return_value = {
        "id_establecimiento": ESTABLECIMIENTO,
        "periodo": {
            "desde": "2026-11-26",
            "hasta": "2026-12-02",
            "zona_horaria": "America/Mexico_City",
        },
        "pedidos_por_dia": [
            {"fecha": "2026-11-26", "cantidad": 0},
            {"fecha": "2026-11-27", "cantidad": 2},
        ],
        "productos_mas_vendidos": [
            {"id_producto": PRODUCTO, "nombre": "Molletes DEMO", "unidades_vendidas": 3}
        ],
    }
    app.dependency_overrides[crear_servicio_indicadores] = lambda: servicio
    try:
        yield TestClient(app), servicio
    finally:
        app.dependency_overrides.pop(crear_servicio_indicadores, None)


def test_indicadores_con_jwt(entorno):
    cliente, servicio = entorno
    r = cliente.get(RUTA, headers={"Authorization": f"Bearer {token()}"})
    assert r.status_code == 200
    assert r.json()["productos_mas_vendidos"][0]["unidades_vendidas"] == 3
    assert r.headers["cache-control"] == "private, no-store"
    servicio.obtener.assert_called_once_with(
        id_actor=ACTOR, id_establecimiento=ESTABLECIMIENTO
    )


def test_sin_jwt_rechazado(entorno):
    cliente, servicio = entorno
    assert cliente.get(RUTA).status_code == 401
    servicio.obtener.assert_not_called()


def test_sin_permiso_rechazado(entorno):
    cliente, servicio = entorno
    servicio.obtener.side_effect = PermisoDenegado("Detalles privados")
    r = cliente.get(RUTA, headers={"Authorization": f"Bearer {token()}"})
    assert r.status_code == 403
    assert "Detalles privados" not in r.text


def test_conexion_fallida_segura(entorno):
    cliente, servicio = entorno
    servicio.obtener.side_effect = OperationalError("Cadena SQL privada")
    r = cliente.get(RUTA, headers={"Authorization": f"Bearer {token()}"})
    assert r.status_code == 503
    assert "Cadena SQL privada" not in r.text


def test_uuid_invalido(entorno):
    cliente, servicio = entorno
    r = cliente.get(
        "/api/v1/admin/establecimientos/no-es-uuid/indicadores",
        headers={"Authorization": f"Bearer {token()}"},
    )
    assert r.status_code == 422
    servicio.obtener.assert_not_called()


def test_ruta_publicada_en_openapi(entorno):
    cliente, _ = entorno
    paths = cliente.get("/openapi.json").json()["paths"]
    assert "get" in paths[
        "/api/v1/admin/establecimientos/{id_establecimiento}/indicadores"
    ]
