
"""Pruebas HTTP del registro autenticado de pedidos."""

from datetime import UTC, datetime, timedelta
from decimal import Decimal
from unittest.mock import Mock
from uuid import UUID

import jwt
import pytest
from fastapi.testclient import TestClient
from psycopg.errors import SerializationFailure

from cafeterias_api.dependencies import crear_servicio_pedidos
from cafeterias_api.domain.excepciones import (
    EstablecimientoNoDisponible,
    ProductoPedidoNoDisponible,
    ProductosPedidoInvalidos,
)
from cafeterias_api.domain.pedidos import PedidoRegistrado
from cafeterias_api.main import app
from cafeterias_api.security.tokens import AUDIENCIA, EMISOR
from cafeterias_api.services.pedidos import ServicioPedidos

CLAVE = "clave-segura-exclusivamente-para-pruebas-pedidos-12345"

USUARIO = UUID("30000000-0000-4000-8000-000000000101")
ESTABLECIMIENTO = UUID("20000000-0000-4000-8000-000000000101")
PRODUCTO = UUID("50000000-0000-4000-8000-000000000101")
PEDIDO = UUID("70000000-0000-4000-8000-000000000101")


def cabeceras() -> dict[str, str]:
    ahora = datetime.now(UTC)

    token = jwt.encode(
        {
            "sub": str(USUARIO),
            "iss": EMISOR,
            "aud": AUDIENCIA,
            "iat": ahora,
            "exp": ahora + timedelta(minutes=5),
        },
        CLAVE,
        algorithm="HS256",
    )

    return {"Authorization": f"Bearer {token}"}


def solicitud() -> dict:
    return {
        "id_establecimiento": str(ESTABLECIMIENTO),
        "productos": [
            {
                "id_producto": str(PRODUCTO),
                "cantidad": 2,
            }
        ],
        "metodo_pago": "EFECTIVO",
    }


@pytest.fixture
def entorno(
    monkeypatch: pytest.MonkeyPatch,
):
    monkeypatch.setenv("CAFETERIAS_JWT_SECRET", CLAVE)

    repositorio = Mock()
    repositorio.registrar.return_value = PedidoRegistrado(
        id_pedido=PEDIDO,
        estado="PENDIENTE",
        total=Decimal("71.00"),
    )

    app.dependency_overrides[crear_servicio_pedidos] = (
        lambda: ServicioPedidos(repositorio)
    )

    try:
        yield TestClient(app), repositorio
    finally:
        app.dependency_overrides.pop(
            crear_servicio_pedidos,
            None,
        )


def test_registrar_pedido_correctamente(entorno) -> None:
    cliente, repositorio = entorno

    respuesta = cliente.post(
        "/api/v1/pedidos",
        json=solicitud(),
        headers=cabeceras(),
    )

    assert respuesta.status_code == 201
    assert respuesta.json() == {
        "id_pedido": str(PEDIDO),
        "estado": "PENDIENTE",
        "total_centavos": 7100,
    }

    argumentos = repositorio.registrar.call_args.kwargs

    assert argumentos["id_usuario"] == USUARIO
    assert argumentos["id_establecimiento"] == ESTABLECIMIENTO
    assert argumentos["productos"][0].cantidad == 2
    assert argumentos["productos"][0].id_producto == PRODUCTO


def test_rechazar_pedido_sin_token(entorno) -> None:
    cliente, repositorio = entorno

    respuesta = cliente.post(
        "/api/v1/pedidos",
        json=solicitud(),
    )

    assert respuesta.status_code == 401
    repositorio.registrar.assert_not_called()


def test_rechazar_token_invalido(entorno) -> None:
    cliente, repositorio = entorno

    respuesta = cliente.post(
        "/api/v1/pedidos",
        json=solicitud(),
        headers={"Authorization": "Bearer token-invalido"},
    )

    assert respuesta.status_code == 401
    repositorio.registrar.assert_not_called()


@pytest.mark.parametrize("cantidad", [0, -1, 21, 1.5, True])
def test_rechazar_cantidad_invalida(entorno, cantidad) -> None:
    cliente, repositorio = entorno
    datos = solicitud()
    datos["productos"][0]["cantidad"] = cantidad

    respuesta = cliente.post(
        "/api/v1/pedidos",
        json=datos,
        headers=cabeceras(),
    )

    assert respuesta.status_code == 422
    repositorio.registrar.assert_not_called()


def test_rechazar_productos_duplicados(entorno) -> None:
    cliente, repositorio = entorno
    datos = solicitud()
    datos["productos"].append(datos["productos"][0].copy())

    respuesta = cliente.post(
        "/api/v1/pedidos",
        json=datos,
        headers=cabeceras(),
    )

    assert respuesta.status_code == 422
    repositorio.registrar.assert_not_called()


def test_rechazar_carrito_vacio(entorno) -> None:
    cliente, repositorio = entorno
    datos = solicitud()
    datos["productos"] = []

    respuesta = cliente.post(
        "/api/v1/pedidos",
        json=datos,
        headers=cabeceras(),
    )

    assert respuesta.status_code == 422
    repositorio.registrar.assert_not_called()


def test_cliente_no_puede_elegir_total_ni_usuario(entorno) -> None:
    cliente, repositorio = entorno
    datos = solicitud()
    datos["id_usuario"] = str(USUARIO)
    datos["total_centavos"] = 1

    respuesta = cliente.post(
        "/api/v1/pedidos",
        json=datos,
        headers=cabeceras(),
    )

    assert respuesta.status_code == 422
    repositorio.registrar.assert_not_called()


@pytest.mark.parametrize(
    ("error", "codigo"),
    [
        (EstablecimientoNoDisponible(), 404),
        (ProductosPedidoInvalidos(), 422),
        (ProductoPedidoNoDisponible(), 409),
        (SerializationFailure("conflicto"), 503),
    ],
)
def test_errores_de_pedido_controlados(
    entorno,
    error: Exception,
    codigo: int,
) -> None:
    cliente, repositorio = entorno
    repositorio.registrar.side_effect = error

    respuesta = cliente.post(
        "/api/v1/pedidos",
        json=solicitud(),
        headers=cabeceras(),
    )

    assert respuesta.status_code == codigo
    assert "conflicto" not in respuesta.text

    if codigo == 503:
        assert respuesta.headers["retry-after"] == "1"


def test_ruta_documentada_en_openapi(entorno) -> None:
    cliente, _ = entorno

    respuesta = cliente.get("/openapi.json")

    assert respuesta.status_code == 200
    assert "/api/v1/pedidos" in respuesta.json()["paths"]

@pytest.mark.parametrize(
    ("comentario", "esperado"),
    [
        ("Sin cebolla", "Sin cebolla"),
        ("  Sin cebolla  ", "Sin cebolla"),
        ("   ", None),
        (None, None),
    ],
)
def test_registrar_comentario_opcional(
    entorno,
    comentario,
    esperado,
) -> None:
    cliente, repositorio = entorno

    datos = solicitud()
    datos["productos"][0]["comentario"] = comentario

    respuesta = cliente.post(
        "/api/v1/pedidos",
        json=datos,
        headers=cabeceras(),
    )

    assert respuesta.status_code == 201

    producto = (
        repositorio.registrar.call_args
        .kwargs["productos"][0]
    )

    assert producto.comentario == esperado


@pytest.mark.parametrize(
    "comentario",
    [
        "x" * 501,
        123,
        "\x00",
    ],
)
def test_rechazar_comentario_invalido(
    entorno,
    comentario,
) -> None:
    cliente, repositorio = entorno

    datos = solicitud()
    datos["productos"][0]["comentario"] = comentario

    respuesta = cliente.post(
        "/api/v1/pedidos",
        json=datos,
        headers=cabeceras(),
    )

    assert respuesta.status_code == 422
    repositorio.registrar.assert_not_called()


@pytest.mark.parametrize("metodo_pago", ["EFECTIVO", "TARJETA_SIMULADA"])
def test_metodos_pago_simulados_aceptados(entorno, metodo_pago: str) -> None:
    """Ambos metodos permitidos llegan al servicio sin cobros reales."""
    cliente, repositorio = entorno
    datos = solicitud()
    datos["metodo_pago"] = metodo_pago

    respuesta = cliente.post(
        "/api/v1/pedidos",
        json=datos,
        headers=cabeceras(),
    )

    assert respuesta.status_code == 201
    assert repositorio.registrar.call_args.kwargs["metodo_pago"] == metodo_pago


@pytest.mark.parametrize(
    "metodo_pago",
    ["TARJETA", "TRANSFERENCIA", "", None, 1],
)
def test_metodo_pago_fuera_de_contrato_es_rechazado(
    entorno, metodo_pago
) -> None:
    """La API debe rechazar cualquier metodo ajeno al contrato simulado."""
    cliente, repositorio = entorno
    datos = solicitud()
    datos["metodo_pago"] = metodo_pago

    respuesta = cliente.post(
        "/api/v1/pedidos",
        json=datos,
        headers=cabeceras(),
    )

    assert respuesta.status_code == 422
    repositorio.registrar.assert_not_called()
