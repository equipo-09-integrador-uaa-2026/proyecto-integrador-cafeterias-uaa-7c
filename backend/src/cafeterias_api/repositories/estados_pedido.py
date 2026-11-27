
"""Actualizaciones de estado autorizadas y transaccionales."""

from typing import Protocol
from uuid import UUID

import psycopg
from psycopg import IsolationLevel
from psycopg.rows import dict_row

from cafeterias_api.domain.excepciones import (
    PedidoNoEncontrado,
    PermisoDenegado,
    TransicionPedidoInvalida,
)
from cafeterias_api.domain.pedidos import (
    TRANSICIONES_PEDIDO,
    EstadoPedidoActualizado,
)
from cafeterias_api.repositories.permisos import (
    CONSULTA_PERMISO_ADMINISTRAR,
)


class RepositorioEstadosPedido(Protocol):
    def cambiar_estado(
        self,
        *,
        id_usuario: UUID,
        id_pedido: UUID,
        nuevo_estado: str,
    ) -> EstadoPedidoActualizado: ...


class RepositorioEstadosPedidoPostgres:
    def __init__(self, dsn: str) -> None:
        self._dsn = dsn

    def _conectar(self) -> psycopg.Connection:
        conexion = psycopg.connect(
            self._dsn,
            row_factory=dict_row,
        )

        try:
            conexion.isolation_level = IsolationLevel.SERIALIZABLE
        except Exception:
            conexion.close()
            raise

        return conexion

    def cambiar_estado(
        self,
        *,
        id_usuario: UUID,
        id_pedido: UUID,
        nuevo_estado: str,
    ) -> EstadoPedidoActualizado:
        with (
            self._conectar() as conexion,
            conexion.cursor() as cursor,
        ):
            # Bloquear el pedido hasta finalizar la
            # actualizacion y el registro de historial.
            cursor.execute(
                """
                SELECT id_establecimiento, estado
                FROM pedido
                WHERE id_pedido = %s
                FOR UPDATE
                """,
                (id_pedido,),
            )

            pedido = cursor.fetchone()

            if pedido is None:
                raise PedidoNoEncontrado(
                    "Pedido no encontrado"
                )

            # Comprobar roles y establecimientos dentro
            # de esta misma transaccion.
            cursor.execute(
                CONSULTA_PERMISO_ADMINISTRAR,
                (
                    pedido["id_establecimiento"],
                    id_usuario,
                ),
            )

            permiso = cursor.fetchone()

            if not permiso or not permiso["permitido"]:
                raise PermisoDenegado(
                    "Sin permiso para gestionar este pedido"
                )

            estado_actual = pedido["estado"]
            permitidos = TRANSICIONES_PEDIDO.get(
                estado_actual,
                frozenset(),
            )

            if nuevo_estado not in permitidos:
                raise TransicionPedidoInvalida(
                    "Transicion de estado no permitida"
                )

            cursor.execute(
                """
                UPDATE pedido
                SET estado = %s
                WHERE id_pedido = %s
                  AND estado = %s
                RETURNING id_pedido, estado
                """,
                (
                    nuevo_estado,
                    id_pedido,
                    estado_actual,
                ),
            )

            actualizado = cursor.fetchone()

            if actualizado is None:
                raise TransicionPedidoInvalida(
                    "El estado del pedido cambio"
                )

            cursor.execute(
                """
                INSERT INTO historial_pedido (
                    id_pedido,
                    estado,
                    cambiado_por
                )
                VALUES (%s, %s, %s)
                """,
                (
                    id_pedido,
                    nuevo_estado,
                    id_usuario,
                ),
            )

            resultado = EstadoPedidoActualizado(
                id_pedido=actualizado["id_pedido"],
                estado=actualizado["estado"],
            )

        return resultado
