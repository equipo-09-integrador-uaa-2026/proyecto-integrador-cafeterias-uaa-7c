"""Lectura de pedidos para gestores, protegida por permisos PostgreSQL."""

from uuid import UUID

import psycopg
from psycopg.rows import dict_row

from cafeterias_api.domain.excepciones import PermisoDenegado
from cafeterias_api.repositories.permisos import CONSULTA_PERMISO_ADMINISTRAR

CONSULTA_PEDIDOS = """
    SELECT p.id_pedido, p.fecha_hora, p.estado, p.total,
           u.nombre AS nombre_cliente
      FROM pedido AS p
      JOIN usuario AS u ON u.id_usuario = p.id_usuario
     WHERE p.id_establecimiento = %s
     ORDER BY p.fecha_hora DESC, p.id_pedido DESC
     LIMIT %s OFFSET %s
"""

CONSULTA_PRODUCTOS = """
    SELECT d.id_pedido, d.id_producto, pr.nombre, d.cantidad, d.comentario
      FROM detalle_pedido AS d
      JOIN producto AS pr ON pr.id_producto = d.id_producto
     WHERE d.id_pedido = ANY(%s::uuid[])
     ORDER BY d.id_pedido, pr.nombre, d.id_producto
"""


class RepositorioPedidosGestorPostgres:
    """Consulta solo pedidos de un establecimiento autorizado."""

    def __init__(self, dsn: str) -> None:
        self._dsn = dsn

    def listar(
        self,
        *,
        id_actor: UUID,
        id_establecimiento: UUID,
        limite: int,
        desplazamiento: int,
    ) -> tuple[list[dict], list[dict]]:
        with (
            psycopg.connect(self._dsn, row_factory=dict_row) as conexion,
            conexion.cursor() as cursor,
        ):
            # El permiso se comprueba en la misma transaccion que la lectura.
            cursor.execute(
                CONSULTA_PERMISO_ADMINISTRAR,
                (id_establecimiento, id_actor),
            )
            fila = cursor.fetchone()
            if not fila or not fila["permitido"]:
                raise PermisoDenegado(
                    "Sin permiso para ver los pedidos del establecimiento"
                )

            cursor.execute(
                CONSULTA_PEDIDOS,
                (id_establecimiento, limite, desplazamiento),
            )
            pedidos = cursor.fetchall()
            if not pedidos:
                return [], []

            ids_pedidos = [pedido["id_pedido"] for pedido in pedidos]
            cursor.execute(CONSULTA_PRODUCTOS, (ids_pedidos,))
            productos = cursor.fetchall()

        return pedidos, productos
