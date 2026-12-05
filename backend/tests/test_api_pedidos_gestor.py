"""Pruebas HTTP de listado de pedidos del gestor."""

from datetime import UTC, datetime, timedelta
from unittest.mock import Mock
from uuid import UUID

import jwt
import pytest
from fastapi.testclient import TestClient
from psycopg import OperationalError

from cafeterias_api.dependencies import crear_servicio_pedidos_gestor
from cafeterias_api.domain.excepciones import PermisoDenegado
from cafeterias_api.main import app
from cafeterias_api.security.tokens import AUDIENCIA, EMISOR
from cafeterias_api.services.pedidos_gestor import ServicioPedidosGestor

ACTOR = UUID("30000000-0000-4000-8000-000000000888")
ESTABLECIMIENTO = UUID("20000000-0000-4000-8000-000000000101")
PEDIDO = UUID("70000000-0000-4000-8000-000000000101")
PRODUCTO = UUID("50000000-0000-4000-8000-000000000101")
CLAVE = "clave-sintetica-de-pruebas-pedidos-gestor-2026-1234567890"
RUTA = f"/api/v1/admin/establecimientos/{ESTABLECIMIENTO}/pedidos"


def token() -> str:
    ahora = datetime.now(UTC)
    return jwt.encode(
        {"sub": str(ACTOR), "iat": ahora, "exp": ahora + timedelta(minutes=5),
         "iss": EMISOR, "aud": AUDIENCIA},
        CLAVE,
        algorithm="HS256",
    )


def cabeceras() -> dict[str, str]:
    return {"Authorization": f"Bearer {token()}"}


@pytest.fixture
def entorno(monkeypatch):
    monkeypatch.setenv("CAFETERIAS_JWT_SECRET", CLAVE)
    servicio = Mock(spec=ServicioPedidosGestor)
    servicio.listar.return_value = [{
        "id_pedido": PEDIDO,
        "nombre_cliente": "Ana Cliente",
        "fecha_hora": datetime(2026, 12, 3, 12, 0, tzinfo=UTC),
        "estado": "PENDIENTE",
        "total_centavos": 7100,
        "productos": [{"id_producto": PRODUCTO, "nombre": "Molletes",
                       "cantidad": 2, "comentario": "Sin cebolla"}],
        "transiciones_permitidas": ["ACEPTADO", "CANCELADO"],
    }]
    app.dependency_overrides[crear_servicio_pedidos_gestor] = lambda: servicio
    try:
        yield TestClient(app), servicio
    finally:
        app.dependency_overrides.pop(crear_servicio_pedidos_gestor, None)


def test_listar_pedidos_autorizados(entorno):
    cliente, servicio = entorno
    respuesta = cliente.get(RUTA, headers=cabeceras())
    assert respuesta.status_code == 200
    assert respuesta.json()[0]["total_centavos"] == 7100
    assert respuesta.json()[0]["nombre_cliente"] == "Ana Cliente"
    assert respuesta.json()[0]["productos"][0]["comentario"] == "Sin cebolla"
    assert "correo" not in respuesta.json()[0]
    assert "id_usuario" not in respuesta.json()[0]
    assert respuesta.json()[0]["productos"][0]["nombre"] == "Molletes"
    assert respuesta.json()[0]["transiciones_permitidas"] == [
        "ACEPTADO", "CANCELADO"
    ]
    assert respuesta.headers["cache-control"] == "private, no-store"
    servicio.listar.assert_called_once_with(
        id_actor=ACTOR, id_establecimiento=ESTABLECIMIENTO,
        limite=50, desplazamiento=0,
    )


def test_paginacion_y_lista_vacia(entorno):
    cliente, servicio = entorno
    servicio.listar.return_value = []
    respuesta = cliente.get(
        RUTA, headers=cabeceras(),
        params={"limite": 7, "desplazamiento": 10},
    )
    assert respuesta.status_code == 200
    assert respuesta.json() == []
    servicio.listar.assert_called_once_with(
        id_actor=ACTOR, id_establecimiento=ESTABLECIMIENTO,
        limite=7, desplazamiento=10,
    )


def test_sin_jwt(entorno):
    cliente, servicio = entorno
    respuesta = cliente.get(RUTA)
    assert respuesta.status_code == 401
    servicio.listar.assert_not_called()


def test_jwt_invalido(entorno):
    cliente, servicio = entorno
    respuesta = cliente.get(RUTA, headers={"Authorization": "Bearer token-invalido"})
    assert respuesta.status_code == 401
    servicio.listar.assert_not_called()


def test_sin_permiso(entorno):
    cliente, servicio = entorno
    servicio.listar.side_effect = PermisoDenegado("Detalle privado")
    respuesta = cliente.get(RUTA, headers=cabeceras())
    assert respuesta.status_code == 403
    assert "Detalle privado" not in respuesta.text


def test_postgresql_caido(entorno):
    cliente, servicio = entorno
    servicio.listar.side_effect = OperationalError("Conexión privada")
    respuesta = cliente.get(RUTA, headers=cabeceras())
    assert respuesta.status_code == 503
    assert respuesta.headers["retry-after"] == "1"
    assert "privada" not in respuesta.text


@pytest.mark.parametrize("parametros", [
    {"limite": 0}, {"limite": 101}, {"desplazamiento": -1},
])
def test_rechaza_paginacion_invalida(entorno, parametros):
    cliente, servicio = entorno
    respuesta = cliente.get(RUTA, headers=cabeceras(), params=parametros)
    assert respuesta.status_code == 422
    servicio.listar.assert_not_called()


def test_uuid_invalido(entorno):
    cliente, servicio = entorno
    respuesta = cliente.get(
        "/api/v1/admin/establecimientos/no-es-uuid/pedidos",
        headers=cabeceras(),
    )
    assert respuesta.status_code == 422
    servicio.listar.assert_not_called()


def test_openapi_publica_ruta(entorno):
    cliente, _ = entorno
    rutas = cliente.get("/openapi.json").json()["paths"]
    assert "get" in rutas[
        "/api/v1/admin/establecimientos/{id_establecimiento}/pedidos"
    ]


def test_comentario_opcional_sin_correo(entorno):
    cliente, servicio = entorno
    servicio.listar.return_value[0]["productos"][0]["comentario"] = None
    respuesta = cliente.get(RUTA, headers=cabeceras())
    assert respuesta.status_code == 200
    pedido = respuesta.json()[0]
    assert pedido["nombre_cliente"] == "Ana Cliente"
    assert pedido["productos"][0]["comentario"] is None
    assert "correo" not in pedido
    assert "correo" not in pedido["productos"][0]


def test_openapi_expone_nombre_y_comentario(entorno):
    cliente, _ = entorno
    schemas = cliente.get("/openapi.json").json()["components"]["schemas"]
    pedido = schemas["PedidoGestorRespuesta"]
    producto = schemas["ProductoPedidoGestorRespuesta"]
    assert "nombre_cliente" in pedido["properties"]
    assert "comentario" in producto["properties"]
    assert "correo" not in pedido["properties"]
