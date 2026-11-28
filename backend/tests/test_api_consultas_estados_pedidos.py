
"""Pruebas HTTP de consultas y cambios de estado de pedidos."""

from datetime import UTC, datetime, timedelta
from decimal import Decimal
from unittest.mock import Mock
from uuid import UUID

import jwt
import pytest
from fastapi.testclient import TestClient
from psycopg.errors import SerializationFailure

from cafeterias_api.dependencies import (
    crear_servicio_estados_pedido,
    crear_servicio_pedidos,
)
from cafeterias_api.domain.excepciones import (
    PedidoNoEncontrado,
    PermisoDenegado,
    TransicionPedidoInvalida,
)
from cafeterias_api.domain.pedidos import (
    DetalleProductoPedido,
    EstadoPedidoActualizado,
    MovimientoEstadoPedido,
    PedidoCompleto,
    ResumenPedido,
)
from cafeterias_api.main import app
from cafeterias_api.security.tokens import AUDIENCIA, EMISOR
from cafeterias_api.services.estados_pedido import ServicioEstadosPedido
from cafeterias_api.services.pedidos import ServicioPedidos

CLAVE = "clave-de-pruebas-para-consultas-y-estados-12345678"
USUARIO = UUID("30000000-0000-4000-8000-000000000101")
ESTABLECIMIENTO = UUID("20000000-0000-4000-8000-000000000101")
PRODUCTO = UUID("50000000-0000-4000-8000-000000000101")
PEDIDO = UUID("70000000-0000-4000-8000-000000000101")


def cabeceras(id_usuario: UUID = USUARIO) -> dict[str, str]:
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

    resumen = ResumenPedido(
        id_pedido=PEDIDO,
        id_establecimiento=ESTABLECIMIENTO,
        id_campus=1,
        fecha_hora=datetime.now(UTC),
        estado="PENDIENTE",
        total=Decimal("71.00"),
        metodo_pago="EFECTIVO",
    )

    repositorio = Mock()
    repositorio.listar_propios.return_value = [resumen]
    repositorio.obtener_propio.return_value = PedidoCompleto(
        resumen=resumen,
        productos=(
            DetalleProductoPedido(
                PRODUCTO,
                2,
                Decimal("35.50"),
            ),
        ),
        historial=(
            MovimientoEstadoPedido(
                "PENDIENTE",
                datetime.now(UTC),
            ),
        ),
    )

    repositorio_estados = Mock()
    repositorio_estados.cambiar_estado.return_value = (
        EstadoPedidoActualizado(
            id_pedido=PEDIDO,
            estado="ACEPTADO",
        )
    )

    app.dependency_overrides[crear_servicio_pedidos] = (
        lambda: ServicioPedidos(repositorio)
    )
    app.dependency_overrides[crear_servicio_estados_pedido] = (
        lambda: ServicioEstadosPedido(repositorio_estados)
    )

    try:
        yield TestClient(app), repositorio, repositorio_estados
    finally:
        app.dependency_overrides.pop(crear_servicio_pedidos, None)
        app.dependency_overrides.pop(
            crear_servicio_estados_pedido,
            None,
        )


def test_listar_solo_pedidos_propios(entorno) -> None:
    cliente, repositorio, _ = entorno

    respuesta = cliente.get(
        "/api/v1/pedidos/mios",
        headers=cabeceras(),
    )

    assert respuesta.status_code == 200
    assert len(respuesta.json()) == 1
    assert respuesta.json()[0]["total_centavos"] == 7100

    repositorio.listar_propios.assert_called_once_with(USUARIO)


def test_consultar_detalle_propio(entorno) -> None:
    cliente, repositorio, _ = entorno

    respuesta = cliente.get(
        f"/api/v1/pedidos/{PEDIDO}",
        headers=cabeceras(),
    )

    assert respuesta.status_code == 200

    datos = respuesta.json()

    assert datos["pedido"]["id_pedido"] == str(PEDIDO)
    assert datos["productos"][0]["cantidad"] == 2
    assert datos["productos"][0]["subtotal_centavos"] == 7100
    assert datos["historial"][0]["estado"] == "PENDIENTE"
    assert datos["productos"][0]["comentario"] is None

    repositorio.obtener_propio.assert_called_once_with(
        USUARIO,
        PEDIDO,
    )


def test_rechazar_consulta_sin_jwt(entorno) -> None:
    cliente, repositorio, _ = entorno

    respuesta = cliente.get("/api/v1/pedidos/mios")

    assert respuesta.status_code == 401
    repositorio.listar_propios.assert_not_called()


def test_no_revelar_pedido_ajeno(entorno) -> None:
    cliente, repositorio, _ = entorno
    repositorio.obtener_propio.side_effect = PedidoNoEncontrado()

    respuesta = cliente.get(
        f"/api/v1/pedidos/{PEDIDO}",
        headers=cabeceras(),
    )

    assert respuesta.status_code == 404


def test_gestor_actualiza_estado(entorno) -> None:
    cliente, _, repositorio = entorno

    respuesta = cliente.patch(
        f"/api/v1/admin/pedidos/{PEDIDO}/estado",
        headers=cabeceras(),
        json={"estado": "ACEPTADO"},
    )

    assert respuesta.status_code == 200
    assert respuesta.json() == {
        "id_pedido": str(PEDIDO),
        "estado": "ACEPTADO",
    }

    repositorio.cambiar_estado.assert_called_once_with(
        id_usuario=USUARIO,
        id_pedido=PEDIDO,
        nuevo_estado="ACEPTADO",
    )


def test_rechazar_estado_sin_token(entorno) -> None:
    cliente, _, repositorio = entorno

    respuesta = cliente.patch(
        f"/api/v1/admin/pedidos/{PEDIDO}/estado",
        json={"estado": "ACEPTADO"},
    )

    assert respuesta.status_code == 401
    repositorio.cambiar_estado.assert_not_called()


def test_rechazar_gestor_sin_permiso(entorno) -> None:
    cliente, _, repositorio = entorno
    repositorio.cambiar_estado.side_effect = PermisoDenegado()

    respuesta = cliente.patch(
        f"/api/v1/admin/pedidos/{PEDIDO}/estado",
        headers=cabeceras(),
        json={"estado": "ACEPTADO"},
    )

    assert respuesta.status_code == 403


def test_rechazar_transicion_invalida(entorno) -> None:
    cliente, _, repositorio = entorno
    repositorio.cambiar_estado.side_effect = (
        TransicionPedidoInvalida()
    )

    respuesta = cliente.patch(
        f"/api/v1/admin/pedidos/{PEDIDO}/estado",
        headers=cabeceras(),
        json={"estado": "ENTREGADO"},
    )

    assert respuesta.status_code == 409


def test_rechazar_estado_desconocido(entorno) -> None:
    cliente, _, repositorio = entorno

    respuesta = cliente.patch(
        f"/api/v1/admin/pedidos/{PEDIDO}/estado",
        headers=cabeceras(),
        json={"estado": "PAGADO"},
    )

    assert respuesta.status_code == 422
    repositorio.cambiar_estado.assert_not_called()


def test_conflicto_transaccional(entorno) -> None:
    cliente, _, repositorio = entorno
    repositorio.cambiar_estado.side_effect = (
        SerializationFailure("conflicto")
    )

    respuesta = cliente.patch(
        f"/api/v1/admin/pedidos/{PEDIDO}/estado",
        headers=cabeceras(),
        json={"estado": "ACEPTADO"},
    )

    assert respuesta.status_code == 503
    assert respuesta.headers["retry-after"] == "1"


def test_openapi_incluye_nuevas_rutas(entorno) -> None:
    cliente, _, _ = entorno

    rutas = cliente.get("/openapi.json").json()["paths"]

    assert "/api/v1/pedidos/mios" in rutas
    assert "/api/v1/pedidos/{id_pedido}" in rutas
    assert "/api/v1/admin/pedidos/{id_pedido}/estado" in rutas

def test_detalle_devuelve_comentario(
    entorno,
) -> None:
    cliente, repositorio, _ = entorno

    pedido = repositorio.obtener_propio.return_value

    repositorio.obtener_propio.return_value = PedidoCompleto(
        resumen=pedido.resumen,
        productos=(
            DetalleProductoPedido(
                id_producto=PRODUCTO,
                cantidad=2,
                precio_unitario=Decimal("35.50"),
                comentario="Sin cebolla",
            ),
        ),
        historial=pedido.historial,
    )

    respuesta = cliente.get(
        f"/api/v1/pedidos/{PEDIDO}",
        headers=cabeceras(),
    )

    assert respuesta.status_code == 200
    assert (
        respuesta.json()["productos"][0]["comentario"]
        == "Sin cebolla"
    )
