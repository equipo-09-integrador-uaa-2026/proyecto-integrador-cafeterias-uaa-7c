
"""Registro transaccional de pedidos en PostgreSQL."""

from typing import Protocol
from uuid import UUID

import psycopg
from psycopg import IsolationLevel
from psycopg.rows import dict_row

from cafeterias_api.domain.excepciones import (
    EstablecimientoNoDisponible,
    PedidoNoEncontrado,
    ProductoPedidoNoDisponible,
    ProductosPedidoInvalidos,
)
from cafeterias_api.domain.pedidos import (
    DetalleProductoPedido,
    LineaPedido,
    MovimientoEstadoPedido,
    PedidoCompleto,
    PedidoRegistrado,
    ResumenPedido,
)
from cafeterias_api.repositories.conexiones_distribuidas import (
    obtener_dsn_fragmento,
    resolver_nodo_establecimiento,
)
from cafeterias_api.repositories.sincronizacion_distribuida import (
    sincronizar_catalogo,
    sincronizar_usuario,
)


class RepositorioPedidos(Protocol):
    def registrar(
        self,
        *,
        id_usuario: UUID,
        id_establecimiento: UUID,
        productos: tuple[LineaPedido, ...],
        metodo_pago: str,
    ) -> PedidoRegistrado: ...

    def listar_propios(
        self,
        id_usuario: UUID,
    ) -> list[ResumenPedido]: ...

    def obtener_propio(
        self,
        id_usuario: UUID,
        id_pedido: UUID,
    ) -> PedidoCompleto: ...


class RepositorioPedidosPostgres:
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

    @staticmethod
    def _convertir_resumen(fila: dict) -> ResumenPedido:
        return ResumenPedido(
            id_pedido=fila["id_pedido"],
            id_establecimiento=fila["id_establecimiento"],
            id_campus=fila["id_campus"],
            fecha_hora=fila["fecha_hora"],
            estado=fila["estado"],
            total=fila["total"],
            metodo_pago=fila["metodo_pago"],
        )

    def _conectar_lectura(self) -> psycopg.Connection:
        conexion = psycopg.connect(
            self._dsn,
            row_factory=dict_row,
        )

        try:
            conexion.isolation_level = IsolationLevel.REPEATABLE_READ
        except Exception:
            conexion.close()
            raise

        return conexion

    def listar_propios(
        self,
        id_usuario: UUID,
    ) -> list[ResumenPedido]:
        consulta = """
            SELECT
                id_pedido,
                id_establecimiento,
                id_campus,
                fecha_hora,
                estado,
                total,
                metodo_pago
            FROM pedido
            WHERE id_usuario = %s
            ORDER BY fecha_hora DESC, id_pedido DESC
            LIMIT 100
        """

        with (
            self._conectar_lectura() as conexion,
            conexion.cursor() as cursor,
        ):
            cursor.execute(consulta, (id_usuario,))
            filas = cursor.fetchall()

        return [
            self._convertir_resumen(fila)
            for fila in filas
        ]

    def obtener_propio(
        self,
        id_usuario: UUID,
        id_pedido: UUID,
    ) -> PedidoCompleto:
        consulta_pedido = """
            SELECT
                id_pedido,
                id_establecimiento,
                id_campus,
                fecha_hora,
                estado,
                total,
                metodo_pago
            FROM pedido
            WHERE id_pedido = %s
              AND id_usuario = %s
        """

        consulta_detalles = """
            SELECT
                id_producto,
                cantidad,
                precio_unitario,
                comentario
            FROM detalle_pedido
            WHERE id_pedido = %s
            ORDER BY id_producto
        """

        consulta_historial = """
            SELECT estado, fecha_hora
            FROM historial_pedido
            WHERE id_pedido = %s
            ORDER BY fecha_hora, id_historial
        """

        with (
            self._conectar_lectura() as conexion,
            conexion.cursor() as cursor,
        ):
            cursor.execute(
                consulta_pedido,
                (id_pedido, id_usuario),
            )

            fila = cursor.fetchone()

            if fila is None:
                raise PedidoNoEncontrado(
                    "Pedido no encontrado"
                )

            resumen = self._convertir_resumen(fila)

            cursor.execute(
                consulta_detalles,
                (id_pedido,),
            )
            filas_detalle = cursor.fetchall()

            cursor.execute(
                consulta_historial,
                (id_pedido,),
            )
            filas_historial = cursor.fetchall()

        productos = tuple(
            DetalleProductoPedido(
                id_producto=fila["id_producto"],
                cantidad=fila["cantidad"],
                precio_unitario=fila["precio_unitario"],
                comentario=fila["comentario"],
            )
            for fila in filas_detalle
        )

        historial = tuple(
            MovimientoEstadoPedido(
                estado=fila["estado"],
                fecha_hora=fila["fecha_hora"],
            )
            for fila in filas_historial
        )

        return PedidoCompleto(
            resumen=resumen,
            productos=productos,
            historial=historial,
        )

    def registrar(
        self,
        *,
        id_usuario: UUID,
        id_establecimiento: UUID,
        productos: tuple[LineaPedido, ...],
        metodo_pago: str,
    ) -> PedidoRegistrado:
        if not productos:
            raise ProductosPedidoInvalidos(
                "El pedido debe contener productos"
            )

        ids = [producto.id_producto for producto in productos]

        if len(ids) != len(set(ids)):
            raise ProductosPedidoInvalidos(
                "El pedido contiene productos duplicados"
            )

        with (
            self._conectar() as conexion,
            conexion.cursor() as cursor,
        ):
            # Obtener campus desde la BD, nunca desde Flutter.
            cursor.execute(
                """
                SELECT cf.id_campus
                FROM establecimiento AS e
                JOIN cafeteria AS cf
                  ON cf.id_cafeteria = e.id_cafeteria
                WHERE e.id_establecimiento = %s
                  AND e.activo = TRUE
                """,
                (id_establecimiento,),
            )

            establecimiento = cursor.fetchone()

            if establecimiento is None:
                raise EstablecimientoNoDisponible(
                    "Establecimiento no encontrado o inactivo"
                )

            # Verificar todos los productos en el mismo
            # establecimiento y comprobar disponibilidad.
            cursor.execute(
                """
                SELECT id_producto, disponible
                FROM menu
                WHERE id_establecimiento = %s
                  AND id_producto = ANY(%s::UUID[])
                """,
                (id_establecimiento, ids),
            )

            filas_menu = cursor.fetchall()
            disponibles = {
                fila["id_producto"]: fila["disponible"]
                for fila in filas_menu
            }

            if len(disponibles) != len(productos):
                raise ProductosPedidoInvalidos(
                    "Hay productos ajenos al establecimiento"
                )

            if not all(disponibles.values()):
                raise ProductoPedidoNoDisponible(
                    "Hay productos no disponibles"
                )

            # Iniciar el pedido con total 0.
            # El trigger de detalle_pedido lo recalculara.
            cursor.execute(
                """
                INSERT INTO pedido (
                    id_usuario,
                    id_establecimiento,
                    id_campus,
                    total,
                    metodo_pago
                )
                VALUES (%s, %s, %s, 0, %s)
                RETURNING id_pedido
                """,
                (
                    id_usuario,
                    id_establecimiento,
                    establecimiento["id_campus"],
                    metodo_pago,
                ),
            )

            encabezado = cursor.fetchone()

            if encabezado is None:
                raise RuntimeError(
                    "No se pudo obtener el identificador del pedido"
                )

            id_pedido: UUID = encabezado["id_pedido"]

            for producto in productos:
                # INSERT SELECT obtiene el precio directamente
                # del menu; no acepta un precio del cliente.
                cursor.execute(
                    """
                    INSERT INTO detalle_pedido (
                        id_pedido,
                        id_producto,
                        cantidad,
                        precio_unitario,
                        comentario
                    )
                    SELECT
                        %s,
                        m.id_producto,
                        %s,
                        m.precio,
                        %s
                    FROM menu AS m
                    WHERE m.id_establecimiento = %s
                    AND m.id_producto = %s
                    AND m.disponible = TRUE
                    RETURNING id_producto
                    """,
                    (
                        id_pedido,
                        producto.cantidad,
                        producto.comentario,
                        id_establecimiento,
                        producto.id_producto,
                    ),
                )

                if cursor.fetchone() is None:
                    raise ProductoPedidoNoDisponible(
                        "Un producto dejo de estar disponible"
                    )

            # Registrar el estado inicial del pedido.
            cursor.execute(
                """
                INSERT INTO historial_pedido (
                    id_pedido,
                    estado,
                    cambiado_por
                )
                VALUES (%s, 'PENDIENTE', %s)
                """,
                (id_pedido, id_usuario),
            )

            # Leer el total calculado por el trigger.
            cursor.execute(
                """
                SELECT id_pedido, estado, total
                FROM pedido
                WHERE id_pedido = %s
                """,
                (id_pedido,),
            )

            resultado = cursor.fetchone()

            if resultado is None:
                raise RuntimeError(
                    "No se encontro el pedido registrado"
                )

            pedido = PedidoRegistrado(
                id_pedido=resultado["id_pedido"],
                estado=resultado["estado"],
                total=resultado["total"],
            )

        # Al salir sin errores se confirma la transaccion.
        # Cualquier excepcion provoca un rollback.
        return pedido


class RepositorioPedidosDistribuido:
    """Enrutamiento de pedidos PostgreSQL por campus."""

    def _repositorio(self, nodo: str) -> RepositorioPedidosPostgres:
        dsn = obtener_dsn_fragmento(
            "DATABASE_URL_PEDIDOS",
            nodo,
        )
        return RepositorioPedidosPostgres(dsn)

    def registrar(
        self,
        *,
        id_usuario: UUID,
        id_establecimiento: UUID,
        productos: tuple[LineaPedido, ...],
        metodo_pago: str,
    ) -> PedidoRegistrado:

        nodo = resolver_nodo_establecimiento(
            id_establecimiento
        )

        sincronizar_usuario(nodo, id_usuario)
        sincronizar_catalogo(nodo, id_establecimiento)

        return self._repositorio(nodo).registrar(
            id_usuario=id_usuario,
            id_establecimiento=id_establecimiento,
            productos=productos,
            metodo_pago=metodo_pago,
        )

    def listar_propios(
        self,
        id_usuario: UUID,
    ) -> list[ResumenPedido]:

        pedidos = []

        for nodo in ("N1", "N2", "N3"):
            pedidos.extend(
                self._repositorio(nodo).listar_propios(
                    id_usuario
                )
            )

        pedidos.sort(
            key=lambda pedido: (
                pedido.fecha_hora,
                pedido.id_pedido,
            ),
            reverse=True,
        )

        return pedidos[:100]

    def obtener_propio(
        self,
        id_usuario: UUID,
        id_pedido: UUID,
    ) -> PedidoCompleto:

        for nodo in ("N1", "N2", "N3"):
            try:
                return self._repositorio(nodo).obtener_propio(
                    id_usuario,
                    id_pedido,
                )
            except PedidoNoEncontrado:
                continue

        raise PedidoNoEncontrado(
            "Pedido no encontrado"
        )