"""Pruebas del formato de pedidos y la tabla real de transiciones."""

from datetime import UTC, datetime
from decimal import Decimal
from unittest.mock import Mock
from uuid import UUID

import pytest

from cafeterias_api.domain.pedidos import TRANSICIONES_PEDIDO
from cafeterias_api.services.pedidos_gestor import ServicioPedidosGestor

ACTOR = UUID("30000000-0000-4000-8000-000000000888")
ESTABLECIMIENTO = UUID("20000000-0000-4000-8000-000000000101")
PEDIDO = UUID("70000000-0000-4000-8000-000000000101")
PRODUCTO = UUID("50000000-0000-4000-8000-000000000101")


@pytest.mark.parametrize(
    ("estado", "esperados"),
    [
        ("PENDIENTE", ["ACEPTADO", "CANCELADO"]),
        ("ACEPTADO", ["EN_PREPARACION", "CANCELADO"]),
        ("EN_PREPARACION", ["LISTO_PARA_RECOGER", "CANCELADO"]),
        ("LISTO_PARA_RECOGER", ["ENTREGADO", "NO_RECOGIDO"]),
        ("ENTREGADO", []),
        ("CANCELADO", []),
        ("NO_RECOGIDO", []),
    ],
)
def test_estados_y_total_en_centavos(estado, esperados):
    assert set(esperados) == TRANSICIONES_PEDIDO[estado]
    repositorio = Mock()
    repositorio.listar.return_value = (
        [
            {
                "id_pedido": PEDIDO,
                "fecha_hora": datetime(2026, 12, 3, 12, tzinfo=UTC),
                "estado": estado,
                "total": Decimal("71.00"),
                "nombre_cliente": "Ana Cliente",
            }
        ],
        [{
            "id_pedido": PEDIDO,
            "id_producto": PRODUCTO,
            "nombre": "Molletes",
            "cantidad": 2,
            "comentario": "Sin cebolla",
        }],
    )
    resultado = ServicioPedidosGestor(repositorio).listar(
        id_actor=ACTOR,
        id_establecimiento=ESTABLECIMIENTO,
        limite=50,
        desplazamiento=0,
    )
    assert resultado[0]["total_centavos"] == 7100
    assert resultado[0]["nombre_cliente"] == "Ana Cliente"
    assert resultado[0]["transiciones_permitidas"] == esperados
    assert resultado[0]["productos"] == [
        {"id_producto": PRODUCTO, "nombre": "Molletes", "cantidad": 2,
         "comentario": "Sin cebolla"}
    ]
    repositorio.listar.assert_called_once_with(
        id_actor=ACTOR,
        id_establecimiento=ESTABLECIMIENTO,
        limite=50,
        desplazamiento=0,
    )


def test_listado_vacio():
    repositorio = Mock()
    repositorio.listar.return_value = ([], [])
    assert ServicioPedidosGestor(repositorio).listar(
        id_actor=ACTOR, id_establecimiento=ESTABLECIMIENTO,
        limite=50, desplazamiento=0,
    ) == []


def test_productos_separados_por_pedido():
    segundo = UUID("70000000-0000-4000-8000-000000000102")
    repositorio = Mock()
    repositorio.listar.return_value = (
        [
            {"id_pedido": PEDIDO, "fecha_hora": datetime.now(UTC),
             "estado": "PENDIENTE", "total": Decimal("12.00"), "nombre_cliente": "Luz"},
            {"id_pedido": segundo, "fecha_hora": datetime.now(UTC),
             "estado": "ENTREGADO", "total": Decimal("7.50"), "nombre_cliente": "Raul"},
        ],
        [{"id_pedido": segundo, "id_producto": PRODUCTO,
          "nombre": "Agua", "cantidad": 1, "comentario": None}],
    )
    resultado = ServicioPedidosGestor(repositorio).listar(
        id_actor=ACTOR, id_establecimiento=ESTABLECIMIENTO,
        limite=50, desplazamiento=0,
    )
    assert resultado[0]["productos"] == []
    assert resultado[1]["productos"][0]["nombre"] == "Agua"
    assert resultado[1]["productos"][0]["comentario"] is None
    assert resultado[1]["nombre_cliente"] == "Raul"
    assert resultado[1]["total_centavos"] == 750
