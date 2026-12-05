"""Verificar aislamiento SQL y ausencia de consultas tras denegacion."""

from unittest.mock import MagicMock
from uuid import UUID

import pytest

from cafeterias_api.domain.excepciones import PermisoDenegado
from cafeterias_api.repositories import pedidos_gestor

ACTOR = UUID("30000000-0000-4000-8000-000000000888")
ESTABLECIMIENTO = UUID("20000000-0000-4000-8000-000000000101")
PEDIDO = UUID("70000000-0000-4000-8000-000000000101")


def crear_cursor(monkeypatch, *, permitido):
    conexion = MagicMock()
    cursor = MagicMock()
    conexion.__enter__.return_value = conexion
    conexion.cursor.return_value.__enter__.return_value = cursor
    cursor.fetchone.return_value = {"permitido": permitido}
    conectar = MagicMock(return_value=conexion)
    monkeypatch.setattr(pedidos_gestor.psycopg, "connect", conectar)
    return cursor, conectar


def test_parametros_sql_y_consultas_por_lotes(monkeypatch):
    cursor, conectar = crear_cursor(monkeypatch, permitido=True)
    pedidos = [{"id_pedido": PEDIDO}]
    detalles = [{"id_pedido": PEDIDO, "cantidad": 2}]
    cursor.fetchall.side_effect = [pedidos, detalles]
    repo = pedidos_gestor.RepositorioPedidosGestorPostgres("dsn-ficticio")
    assert repo.listar(
        id_actor=ACTOR, id_establecimiento=ESTABLECIMIENTO,
        limite=20, desplazamiento=4,
    ) == (pedidos, detalles)
    assert cursor.execute.call_count == 3
    consulta_pedidos = cursor.execute.call_args_list[1].args[0]
    consulta_productos = cursor.execute.call_args_list[2].args[0]
    assert "JOIN usuario AS u ON u.id_usuario = p.id_usuario" in consulta_pedidos
    assert "u.nombre AS nombre_cliente" in consulta_pedidos
    assert "u.correo" not in consulta_pedidos
    assert "d.comentario" in consulta_productos
    assert cursor.execute.call_args_list[0].args[1] == (ESTABLECIMIENTO, ACTOR)
    assert cursor.execute.call_args_list[1].args[1] == (ESTABLECIMIENTO, 20, 4)
    assert cursor.execute.call_args_list[2].args[1] == ([PEDIDO],)
    conectar.assert_called_once()


def test_no_consultar_pedidos_sin_permiso(monkeypatch):
    cursor, _ = crear_cursor(monkeypatch, permitido=False)
    repo = pedidos_gestor.RepositorioPedidosGestorPostgres("dsn-ficticio")
    with pytest.raises(PermisoDenegado):
        repo.listar(
            id_actor=ACTOR, id_establecimiento=ESTABLECIMIENTO,
            limite=50, desplazamiento=0,
        )
    assert cursor.execute.call_count == 1


def test_no_consultar_detalles_si_no_hay_pedidos(monkeypatch):
    cursor, _ = crear_cursor(monkeypatch, permitido=True)
    cursor.fetchall.return_value = []
    repo = pedidos_gestor.RepositorioPedidosGestorPostgres("dsn-ficticio")
    assert repo.listar(
        id_actor=ACTOR, id_establecimiento=ESTABLECIMIENTO,
        limite=50, desplazamiento=0,
    ) == ([], [])
    assert cursor.execute.call_count == 2
