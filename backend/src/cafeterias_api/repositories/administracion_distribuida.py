"""Enrutamiento de operaciones administrativas por fragmento."""

from datetime import datetime
from uuid import UUID

import psycopg

from cafeterias_api.domain.excepciones import PedidoNoEncontrado
from cafeterias_api.domain.pedidos import EstadoPedidoActualizado
from cafeterias_api.repositories.conexiones_distribuidas import (
    obtener_dsn_fragmento,
    resolver_nodo_establecimiento,
)
from cafeterias_api.repositories.estados_pedido import (
    RepositorioEstadosPedidoPostgres,
)
from cafeterias_api.repositories.indicadores import (
    RepositorioIndicadoresPostgres,
)
from cafeterias_api.repositories.pedidos_gestor import (
    RepositorioPedidosGestorPostgres,
)


from cafeterias_api.repositories.sincronizacion_distribuida import sincronizar_permiso


class RepositorioPedidosGestorDistribuido:

    def listar(
        self,
        *,
        id_actor: UUID,
        id_establecimiento: UUID,
        limite: int,
        desplazamiento: int,
    ) -> tuple[list[dict], list[dict]]:

        nodo = resolver_nodo_establecimiento(
            id_establecimiento
        )

        sincronizar_permiso(nodo, id_actor, id_establecimiento)

        dsn = obtener_dsn_fragmento(
            "DATABASE_URL_INDICADORES",
            nodo,
        )

        return RepositorioPedidosGestorPostgres(dsn).listar(
            id_actor=id_actor,
            id_establecimiento=id_establecimiento,
            limite=limite,
            desplazamiento=desplazamiento,
        )


class RepositorioEstadosPedidoDistribuido:

    def cambiar_estado(
        self,
        *,
        id_usuario: UUID,
        id_pedido: UUID,
        nuevo_estado: str,
    ) -> EstadoPedidoActualizado:

        for nodo in ("N1", "N2", "N3"):
            dsn = obtener_dsn_fragmento(
                "DATABASE_URL_WRITE",
                nodo,
            )

            with psycopg.connect(dsn) as conexion:
                fila = conexion.execute(
                    "SELECT id_establecimiento FROM pedido WHERE id_pedido = %s",
                    (id_pedido,),
                ).fetchone()
            if fila is None:
                continue
            sincronizar_permiso(nodo, id_usuario, fila[0])
            try:
                return RepositorioEstadosPedidoPostgres(
                    dsn
                ).cambiar_estado(
                    id_usuario=id_usuario,
                    id_pedido=id_pedido,
                    nuevo_estado=nuevo_estado,
                )
            except PedidoNoEncontrado:
                continue

        raise PedidoNoEncontrado(
            "Pedido no encontrado"
        )


class RepositorioIndicadoresDistribuido:

    def consultar(
        self,
        *,
        id_actor: UUID,
        id_establecimiento: UUID,
        inicio: datetime,
        fin_exclusivo: datetime,
    ) -> tuple[list[dict], list[dict]]:

        nodo = resolver_nodo_establecimiento(
            id_establecimiento
        )

        sincronizar_permiso(nodo, id_actor, id_establecimiento)

        dsn = obtener_dsn_fragmento(
            "DATABASE_URL_INDICADORES",
            nodo,
        )

        return RepositorioIndicadoresPostgres(dsn).consultar(
            id_actor=id_actor,
            id_establecimiento=id_establecimiento,
            inicio=inicio,
            fin_exclusivo=fin_exclusivo,
        )