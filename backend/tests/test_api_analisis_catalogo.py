"""Pruebas del endpoint privado de tres graficas Matplotlib."""

from datetime import UTC, datetime, timedelta
from unittest.mock import Mock
from uuid import UUID

import jwt
import pytest
from fastapi.testclient import TestClient
from psycopg import OperationalError

from cafeterias_api.dependencies import crear_servicio_analisis_catalogo
from cafeterias_api.domain.excepciones import PermisoDenegado
from cafeterias_api.main import app
from cafeterias_api.security.tokens import AUDIENCIA, EMISOR
from cafeterias_api.services.analisis_catalogo import ServicioAnalisisCatalogo

ACTOR = UUID("30000000-0000-4000-8000-000000000101")
CLAVE = "clave-sintetica-analisis-catalogo-12345678901234567890"
RUTA = "/api/v1/admin/analisis-catalogo"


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
    servicio = Mock(spec=ServicioAnalisisCatalogo)
    servicio.obtener.return_value = {
        "total_campus": 3,
        "total_establecimientos_activos": 2,
        "total_productos_menu": 11,
        "graficas": {
            "establecimientos_por_campus": "aW1hZ2Vu",
            "disponibilidad_menu_por_campus": "aW1hZ2Vu",
            "precio_promedio_por_campus": "aW1hZ2Vu",
        },
    }
    app.dependency_overrides[crear_servicio_analisis_catalogo] = lambda: servicio
    try:
        yield TestClient(app), servicio
    finally:
        app.dependency_overrides.pop(crear_servicio_analisis_catalogo, None)


def test_admin_autenticado_obtiene_tres_graficas(entorno) -> None:
    cliente, servicio = entorno
    respuesta = cliente.get(RUTA, headers={"Authorization": f"Bearer {token()}"})
    assert respuesta.status_code == 200
    assert respuesta.json()["total_campus"] == 3
    assert len(respuesta.json()["graficas"]) == 3
    assert respuesta.headers["cache-control"] == "private, no-store"
    servicio.obtener.assert_called_once_with(id_actor=ACTOR)


def test_sin_jwt_es_rechazado(entorno) -> None:
    cliente, servicio = entorno
    assert cliente.get(RUTA).status_code == 401
    servicio.obtener.assert_not_called()


def test_sin_permiso_devuelve_403(entorno) -> None:
    cliente, servicio = entorno
    servicio.obtener.side_effect = PermisoDenegado("datos privados")
    respuesta = cliente.get(RUTA, headers={"Authorization": f"Bearer {token()}"})
    assert respuesta.status_code == 403
    assert "datos privados" not in respuesta.text


def test_error_postgresql_no_expone_credenciales(entorno) -> None:
    cliente, servicio = entorno
    servicio.obtener.side_effect = OperationalError("cadena privada")
    respuesta = cliente.get(RUTA, headers={"Authorization": f"Bearer {token()}"})
    assert respuesta.status_code == 503
    assert "cadena privada" not in respuesta.text


def test_ruta_autenticada_publicada_en_openapi(entorno) -> None:
    cliente, _servicio = entorno
    operacion = cliente.get("/openapi.json").json()["paths"][RUTA]["get"]
    assert any("HTTPBearer" in item for item in operacion["security"])