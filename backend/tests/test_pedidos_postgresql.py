
"""Pruebas SQL del registro transaccional de pedidos."""

from decimal import Decimal
from unittest.mock import MagicMock
from uuid import UUID

import pytest

from cafeterias_api.domain.pedidos import LineaPedido
from cafeterias_api.repositories.pedidos import (
    RepositorioPedidosPostgres,
)

USUARIO = UUID("30000000-0000-4000-8000-000000000101")
ESTABLECIMIENTO = UUID("20000000-0000-4000-8000-000000000101")
PRODUCTO = UUID("50000000-0000-4000-8000-000000000101")
PEDIDO = UUID("70000000-0000-4000-8000-000000000101")


def preparar_simulacion(
    monkeypatch: pytest.MonkeyPatch,
) -> tuple[RepositorioPedidosPostgres, MagicMock, MagicMock]:
    conexion = MagicMock()
    conexion.__enter__.return_value = conexion

    cursor = (
        conexion.cursor.return_value
        .__enter__.return_value
    )

    cursor.fetchone.side_effect = [
        {"id_campus": 1},
        {"id_pedido": PEDIDO},
        {"id_producto": PRODUCTO},
        {
            "id_pedido": PEDIDO,
            "estado": "PENDIENTE",
            "total": Decimal("71.00"),
        },
    ]

    cursor.fetchall.return_value = [
        {"id_producto": PRODUCTO, "disponible": True}
    ]

    monkeypatch.setattr(
        "cafeterias_api.repositories.pedidos.psycopg.connect",
        lambda *args, **kwargs: conexion,
    )

    repositorio = RepositorioPedidosPostgres(
        "postgresql://pruebas.invalid/db"
    )

    return repositorio, conexion, cursor


def datos_pedido() -> dict:
    return {
        "id_usuario": USUARIO,
        "id_establecimiento": ESTABLECIMIENTO,
        "productos": (LineaPedido(PRODUCTO, 2),),
        "metodo_pago": "EFECTIVO",
    }


def test_registro_utiliza_precio_y_trigger_postgresql(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    repositorio, conexion, cursor = preparar_simulacion(monkeypatch)

    pedido = repositorio.registrar(**datos_pedido())

    assert pedido.id_pedido == PEDIDO
    assert pedido.estado == "PENDIENTE"
    assert pedido.total == Decimal("71.00")

    llamadas = cursor.execute.call_args_list
    consultas = [llamada.args[0] for llamada in llamadas]

    assert len(consultas) == 6
    assert "INSERT INTO pedido" in consultas[2]
    assert "INSERT INTO detalle_pedido" in consultas[3]
    assert "FROM menu AS m" in consultas[3]
    assert "m.precio" in consultas[3]
    assert "INSERT INTO historial_pedido" in consultas[4]

    # Se guarda el precio de BD, no uno recibido del cliente.
    assert llamadas[3].args[1] == (
        PEDIDO,
        2,
        None,
        ESTABLECIMIENTO,
        PRODUCTO,
    )

    # El usuario autenticado se incorpora como parametro SQL.
    assert llamadas[2].args[1][0] == USUARIO
    assert str(USUARIO) not in consultas[2]

    from psycopg import IsolationLevel

    assert conexion.isolation_level is IsolationLevel.SERIALIZABLE


def test_error_en_detalle_provoca_rollback(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    repositorio, conexion, cursor = preparar_simulacion(monkeypatch)

    cursor.execute.side_effect = [
        None,
        None,
        None,
        RuntimeError("Fallo simulado del detalle"),
    ]

    with pytest.raises(RuntimeError, match="Fallo simulado"):
        repositorio.registrar(**datos_pedido())

    # El gestor transaccional recibe el error y no confirma.
    salida = conexion.__exit__.call_args.args

    assert salida[0] is RuntimeError

def test_registrar_pedido_con_comentario(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    repositorio, _, cursor = preparar_simulacion(
        monkeypatch
    )

    datos = datos_pedido()
    datos["productos"] = (
        LineaPedido(
            PRODUCTO,
            2,
            "Sin cebolla",
        ),
    )

    resultado = repositorio.registrar(**datos)

    assert resultado.total == Decimal("71.00")

    consulta, parametros = (
        cursor.execute.call_args_list[3].args
    )

    assert "comentario" in consulta
    assert parametros == (
        PEDIDO,
        2,
        "Sin cebolla",
        ESTABLECIMIENTO,
        PRODUCTO,
    )

    # El comentario es un parametro, no parte del SQL.
    assert "Sin cebolla" not in consulta
