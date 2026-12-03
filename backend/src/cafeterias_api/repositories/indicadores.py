"""Consultas agregadas de pedidos con autorización por establecimiento."""

from datetime import datetime
from uuid import UUID

import psycopg
from psycopg.rows import dict_row

from cafeterias_api.domain.excepciones import PermisoDenegado
from cafeterias_api.repositories.permisos import CONSULTA_PERMISO_ADMINISTRAR


class RepositorioIndicadoresPostgres:
    """Lecturas acotadas a un establecimiento y un periodo."""

    def __init__(self, dsn: str) -> None:
        self._dsn = dsn

    def consultar(
        self,
        *,
        id_actor: UUID,
        id_establecimiento: UUID,
        inicio: datetime,
        fin_exclusivo: datetime,
    ) -> tuple[list[dict], list[dict]]:
        consulta_dias = """
            SELECT (p.fecha_hora AT TIME ZONE 'America/Mexico_City')::date AS fecha,
                   COUNT(*)::integer AS cantidad
              FROM pedido AS p
             WHERE p.id_establecimiento = %s
               AND p.fecha_hora >= %s
               AND p.fecha_hora < %s
             GROUP BY 1
             ORDER BY 1
        """
        consulta_productos = """
            SELECT dp.id_producto,
                   pr.nombre,
                   SUM(dp.cantidad)::bigint AS unidades_vendidas
              FROM pedido AS p
              JOIN detalle_pedido AS dp ON dp.id_pedido = p.id_pedido
              JOIN producto AS pr ON pr.id_producto = dp.id_producto
             WHERE p.id_establecimiento = %s
               AND p.estado = 'ENTREGADO'
               AND p.fecha_hora >= %s
               AND p.fecha_hora < %s
             GROUP BY dp.id_producto, pr.nombre
             ORDER BY unidades_vendidas DESC, pr.nombre ASC, dp.id_producto ASC
             LIMIT 5
        """

        # Tres SELECT dentro de una conexión/transacción; sin privilegios de escritura.
        with (
            psycopg.connect(self._dsn, row_factory=dict_row) as conexion,
            conexion.cursor() as cursor,
        ):
            cursor.execute(
                CONSULTA_PERMISO_ADMINISTRAR,
                (id_establecimiento, id_actor),
            )
            permiso = cursor.fetchone()
            if not permiso or not permiso["permitido"]:
                raise PermisoDenegado("Sin permiso sobre el establecimiento")

            parametros = (id_establecimiento, inicio, fin_exclusivo)
            cursor.execute(consulta_dias, parametros)
            dias = cursor.fetchall()
            cursor.execute(consulta_productos, parametros)
            productos = cursor.fetchall()

        return dias, productos
