
"""Endpoint autenticado de registro de pedidos."""

from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, status
from psycopg.errors import (
    CheckViolation,
    DeadlockDetected,
    ForeignKeyViolation,
    NumericValueOutOfRange,
    SerializationFailure,
    UniqueViolation,
)

from cafeterias_api.dependencies import crear_servicio_pedidos
from cafeterias_api.domain.excepciones import (
    EstablecimientoNoDisponible,
    PedidoNoEncontrado,
    ProductoPedidoNoDisponible,
    ProductosPedidoInvalidos,
)
from cafeterias_api.domain.pedidos import (
    LineaPedido,
    PedidoCompleto,
    ResumenPedido,
)
from cafeterias_api.schemas.pedidos import (
    DetalleProductoRespuesta,
    MovimientoEstadoRespuesta,
    PedidoCompletoRespuesta,
    PedidoCreadoRespuesta,
    PedidoCrearSolicitud,
    PedidoResumenRespuesta,
)
from cafeterias_api.security.tokens import obtener_usuario_autenticado
from cafeterias_api.services.pedidos import ServicioPedidos

router = APIRouter(
    prefix="/api/v1/pedidos",
    tags=["Pedidos"],
)

UsuarioDep = Annotated[
    UUID,
    Depends(obtener_usuario_autenticado),
]

ServicioDep = Annotated[
    ServicioPedidos,
    Depends(crear_servicio_pedidos),
]


def convertir_resumen(
    pedido: ResumenPedido,
) -> PedidoResumenRespuesta:
    return PedidoResumenRespuesta(
        id_pedido=pedido.id_pedido,
        id_establecimiento=pedido.id_establecimiento,
        id_campus=pedido.id_campus,
        fecha_hora=pedido.fecha_hora,
        estado=pedido.estado,
        total_centavos=int(pedido.total * 100),
        metodo_pago=pedido.metodo_pago,
    )


def convertir_pedido_completo(
    pedido: PedidoCompleto,
) -> PedidoCompletoRespuesta:
    return PedidoCompletoRespuesta(
        pedido=convertir_resumen(pedido.resumen),
        productos=[
            DetalleProductoRespuesta(
                id_producto=producto.id_producto,
                cantidad=producto.cantidad,
                precio_unitario_centavos=int(
                    producto.precio_unitario * 100
                ),
                subtotal_centavos=int(
                    producto.precio_unitario
                    * producto.cantidad
                    * 100
                ),
                comentario=producto.comentario,
            )
            for producto in pedido.productos
        ],
        historial=[
            MovimientoEstadoRespuesta(
                estado=movimiento.estado,
                fecha_hora=movimiento.fecha_hora,
            )
            for movimiento in pedido.historial
        ],
    )

@router.get(
    "/mios",
    response_model=list[PedidoResumenRespuesta],
)
def listar_mis_pedidos(
    id_usuario: UsuarioDep,
    servicio: ServicioDep,
) -> list[PedidoResumenRespuesta]:
    pedidos = servicio.listar_propios(id_usuario)

    return [
        convertir_resumen(pedido)
        for pedido in pedidos
    ]


@router.get(
    "/{id_pedido}",
    response_model=PedidoCompletoRespuesta,
    responses={
        401: {"description": "Autenticacion requerida"},
        404: {"description": "Pedido no encontrado"},
    },
)
def obtener_mi_pedido(
    id_pedido: UUID,
    id_usuario: UsuarioDep,
    servicio: ServicioDep,
) -> PedidoCompletoRespuesta:
    try:
        pedido = servicio.obtener_propio(
            id_usuario,
            id_pedido,
        )
    except PedidoNoEncontrado as error:
        raise HTTPException(
            status_code=404,
            detail="Pedido no encontrado",
        ) from error

    return convertir_pedido_completo(pedido)

@router.post(
    "",
    status_code=status.HTTP_201_CREATED,
    response_model=PedidoCreadoRespuesta,
    responses={
        401: {"description": "Autenticacion requerida"},
        404: {"description": "Establecimiento inexistente o inactivo"},
        409: {"description": "Conflicto de productos o referencias"},
        422: {"description": "Datos invalidos"},
        503: {"description": "Conflicto transaccional temporal"},
    },
)
def registrar_pedido(
    solicitud: PedidoCrearSolicitud,
    id_usuario: UsuarioDep,
    servicio: ServicioDep,
) -> PedidoCreadoRespuesta:
    productos = tuple(
        LineaPedido(
            id_producto=item.id_producto,
            cantidad=item.cantidad,
            comentario=item.comentario,
        )
        for item in solicitud.productos
    )

    try:
        pedido = servicio.registrar(
            id_usuario=id_usuario,
            id_establecimiento=solicitud.id_establecimiento,
            productos=productos,
            metodo_pago=solicitud.metodo_pago,
        )

    except EstablecimientoNoDisponible as error:
        raise HTTPException(
            status_code=404,
            detail="Establecimiento no encontrado o inactivo",
        ) from error

    except ProductosPedidoInvalidos as error:
        raise HTTPException(
            status_code=422,
            detail="Productos invalidos para este establecimiento",
        ) from error

    except ProductoPedidoNoDisponible as error:
        raise HTTPException(
            status_code=409,
            detail="Uno o mas productos no estan disponibles",
        ) from error

    except (ForeignKeyViolation, UniqueViolation) as error:
        raise HTTPException(
            status_code=409,
            detail="No se pudo registrar el pedido por un conflicto",
        ) from error

    except (CheckViolation, NumericValueOutOfRange) as error:
        raise HTTPException(
            status_code=422,
            detail="El pedido excede las restricciones permitidas",
        ) from error

    except (SerializationFailure, DeadlockDetected) as error:
        raise HTTPException(
            status_code=503,
            detail="Conflicto transaccional; intente nuevamente",
            headers={"Retry-After": "1"},
        ) from error

    return PedidoCreadoRespuesta(
        id_pedido=pedido.id_pedido,
        estado=pedido.estado,
        total_centavos=int(pedido.total * 100),
    )
