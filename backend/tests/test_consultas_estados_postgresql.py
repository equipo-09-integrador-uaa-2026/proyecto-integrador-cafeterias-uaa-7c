
"""Pruebas de consultas SQL y transiciones transaccionales."""

from datetime import UTC, datetime
from decimal import Decimal
from unittest.mock import MagicMock
from uuid import UUID

import pytest

from cafeterias_api.domain.excepciones import (
    PedidoNoEncontrado,
    PermisoDenegado,
    TransicionPedidoInvalida,
)
from cafeterias_api.repositories.estados_pedido import (
    RepositorioEstadosPedidoPostgres,
)
from cafeterias_api.repositories.pedidos import (
    RepositorioPedidosPostgres,
)

USUARIO = UUID("30000000-0000-4000-8000-000000000101")
ESTABLECIMIENTO = UUID("20000000-0000-4000-8000-000000000101")
PRODUCTO = UUID("50000000-0000-4000-8000-000000000101")
PEDIDO = UUID("70000000-0000-4000-8000-000000000101")


def simular_conexion(monkeypatch, modulo):
    conexion = MagicMock()
    conexion.__enter__.return_value = conexion
    cursor = (
        conexion.cursor.return_value
        .__enter__.return_value
    )

    monkeypatch.setattr(
        f"{modulo}.psycopg.connect",
        lambda *args, **kwargs: conexion,
    )

    return conexion, cursor


def fila_pedido() -> dict:
    return {
        "id_pedido": PEDIDO,
        "id_establecimiento": ESTABLECIMIENTO,
        "id_campus": 1,
        "fecha_hora": datetime.now(UTC),
        "estado": "PENDIENTE",
        "total": Decimal("71.00"),
        "metodo_pago": "EFECTIVO",
    }


def test_listado_filtra_por_usuario(monkeypatch) -> None:
    _, cursor = simular_conexion(
        monkeypatch,
        "cafeterias_api.repositories.pedidos",
    )

    cursor.fetchall.return_value = [fila_pedido()]

    repositorio = RepositorioPedidosPostgres("dsn-prueba")
    pedidos = repositorio.listar_propios(USUARIO)

    assert len(pedidos) == 1
    assert pedidos[0].total == Decimal("71.00")

    consulta, parametros = cursor.execute.call_args.args

    assert "WHERE id_usuario = %s" in consulta
    assert parametros == (USUARIO,)


def test_detalle_valida_propietario_antes_de_consultar(
    monkeypatch,
) -> None:
    _, cursor = simular_conexion(
        monkeypatch,
        "cafeterias_api.repositories.pedidos",
    )

    cursor.fetchone.return_value = None

    repositorio = RepositorioPedidosPostgres("dsn-prueba")

    with pytest.raises(PedidoNoEncontrado):
        repositorio.obtener_propio(USUARIO, PEDIDO)

    consulta, parametros = cursor.execute.call_args.args

    assert "id_pedido = %s" in consulta
    assert "id_usuario = %s" in consulta
    assert parametros == (PEDIDO, USUARIO)
    assert cursor.execute.call_count == 1


def test_detalle_recupera_productos_e_historial(
    monkeypatch,
) -> None:
    _, cursor = simular_conexion(
        monkeypatch,
        "cafeterias_api.repositories.pedidos",
    )

    cursor.fetchone.return_value = fila_pedido()
    cursor.fetchall.side_effect = [
        [{
            "id_producto": PRODUCTO,
            "cantidad": 2,
            "precio_unitario": Decimal("35.50"),
            "comentario": "Sin cebolla",
        }],
        [{
            "estado": "PENDIENTE",
            "fecha_hora": datetime.now(UTC),
        }],
    ]

    repositorio = RepositorioPedidosPostgres("dsn-prueba")
    resultado = repositorio.obtener_propio(USUARIO, PEDIDO)

    assert resultado.resumen.id_pedido == PEDIDO
    assert resultado.productos[0].cantidad == 2
    assert resultado.historial[0].estado == "PENDIENTE"
    assert cursor.execute.call_count == 3
    assert resultado.productos[0].comentario == "Sin cebolla"
    consulta_detalles = cursor.execute.call_args_list[1].args[0]
    assert "comentario" in consulta_detalles


def test_transicion_autorizada_es_atomica(monkeypatch) -> None:
    conexion, cursor = simular_conexion(
        monkeypatch,
        "cafeterias_api.repositories.estados_pedido",
    )

    cursor.fetchone.side_effect = [
        {
            "id_establecimiento": ESTABLECIMIENTO,
            "estado": "PENDIENTE",
        },
        {"permitido": True},
        {
            "id_pedido": PEDIDO,
            "estado": "ACEPTADO",
        },
    ]

    repositorio = RepositorioEstadosPedidoPostgres(
        "dsn-prueba"
    )

    resultado = repositorio.cambiar_estado(
        id_usuario=USUARIO,
        id_pedido=PEDIDO,
        nuevo_estado="ACEPTADO",
    )

    assert resultado.estado == "ACEPTADO"

    llamadas = cursor.execute.call_args_list

    assert len(llamadas) == 4
    assert "FOR UPDATE" in llamadas[0].args[0]
    assert "SELECT EXISTS" in llamadas[1].args[0]
    assert llamadas[1].args[1] == (ESTABLECIMIENTO, USUARIO)
    assert "UPDATE pedido" in llamadas[2].args[0]
    assert llamadas[2].args[1] == (
        "ACEPTADO",
        PEDIDO,
        "PENDIENTE",
    )
    assert "INSERT INTO historial_pedido" in llamadas[3].args[0]
    assert llamadas[3].args[1] == (
        PEDIDO,
        "ACEPTADO",
        USUARIO,
    )

    from psycopg import IsolationLevel

    assert conexion.isolation_level is IsolationLevel.SERIALIZABLE


def test_sin_permiso_no_actualiza_pedido(monkeypatch) -> None:
    _, cursor = simular_conexion(
        monkeypatch,
        "cafeterias_api.repositories.estados_pedido",
    )

    cursor.fetchone.side_effect = [
        {
            "id_establecimiento": ESTABLECIMIENTO,
            "estado": "PENDIENTE",
        },
        {"permitido": False},
    ]

    repositorio = RepositorioEstadosPedidoPostgres(
        "dsn-prueba"
    )

    with pytest.raises(PermisoDenegado):
        repositorio.cambiar_estado(
            id_usuario=USUARIO,
            id_pedido=PEDIDO,
            nuevo_estado="ACEPTADO",
        )

    assert cursor.execute.call_count == 2


def test_saltar_estados_es_invalido(monkeypatch) -> None:
    _, cursor = simular_conexion(
        monkeypatch,
        "cafeterias_api.repositories.estados_pedido",
    )

    cursor.fetchone.side_effect = [
        {
            "id_establecimiento": ESTABLECIMIENTO,
            "estado": "PENDIENTE",
        },
        {"permitido": True},
    ]

    repositorio = RepositorioEstadosPedidoPostgres(
        "dsn-prueba"
    )

    with pytest.raises(TransicionPedidoInvalida):
        repositorio.cambiar_estado(
            id_usuario=USUARIO,
            id_pedido=PEDIDO,
            nuevo_estado="ENTREGADO",
        )

    assert cursor.execute.call_count == 2


def test_error_en_historial_revierte_transaccion(
    monkeypatch,
) -> None:
    conexion, cursor = simular_conexion(
        monkeypatch,
        "cafeterias_api.repositories.estados_pedido",
    )

    cursor.fetchone.side_effect = [
        {
            "id_establecimiento": ESTABLECIMIENTO,
            "estado": "PENDIENTE",
        },
        {"permitido": True},
        {
            "id_pedido": PEDIDO,
            "estado": "ACEPTADO",
        },
    ]

    cursor.execute.side_effect = [
        None,
        None,
        None,
        RuntimeError("Fallo simulado del historial"),
    ]

    repositorio = RepositorioEstadosPedidoPostgres(
        "dsn-prueba"
    )

    with pytest.raises(RuntimeError, match="Fallo simulado"):
        repositorio.cambiar_estado(
            id_usuario=USUARIO,
            id_pedido=PEDIDO,
            nuevo_estado="ACEPTADO",
        )

    assert conexion.__exit__.call_args.args[0] is RuntimeError
