
"""Endpoints administrativos protegidos mediante JWT."""

from collections.abc import Callable
from typing import Annotated, TypeVar
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, Response, status
from psycopg.errors import (
    DeadlockDetected,
    ForeignKeyViolation,
    SerializationFailure,
    UniqueViolation,
)

from cafeterias_api.dependencies import (
    crear_servicio_administracion,
    crear_servicio_estados_pedido,
)
from cafeterias_api.domain.excepciones import (
    PedidoNoEncontrado,
    PermisoDenegado,
    ProductoNoEncontrado,
    TransicionPedidoInvalida,
)
from cafeterias_api.schemas.administracion import (
    MenuActualizarSolicitud,
    ProductoCreadoRespuesta,
    ProductoCrearSolicitud,
    ProductoEditarSolicitud,
)
from cafeterias_api.schemas.pedidos import (
    EstadoPedidoRespuesta,
    EstadoPedidoSolicitud,
)
from cafeterias_api.security.tokens import obtener_usuario_autenticado
from cafeterias_api.services.administracion import (
    ServicioAdministracionCatalogo,
)
from cafeterias_api.services.estados_pedido import (
    ServicioEstadosPedido,
)

router = APIRouter(
    prefix="/api/v1/admin",
    tags=["Administracion"],
    responses={
        401: {"description": "Autenticacion requerida"},
        403: {"description": "Permiso denegado"},
        404: {"description": "Producto no encontrado"},
        409: {"description": "Conflicto de integridad"},
        422: {"description": "Datos o referencias invalidos"},
        503: {"description": "Conflicto transaccional temporal"},
    },
)

ServicioDep = Annotated[
    ServicioAdministracionCatalogo,
    Depends(crear_servicio_administracion),
]

UsuarioDep = Annotated[
    UUID,
    Depends(obtener_usuario_autenticado),
]

ServicioEstadosDep = Annotated[
    ServicioEstadosPedido,
    Depends(crear_servicio_estados_pedido),
]


T = TypeVar("T")


def ejecutar_operacion(
    operacion: Callable[[], T],
) -> T:
    """Convertir errores conocidos a respuestas HTTP seguras."""

    try:
        return operacion()

    except PermisoDenegado as error:
        raise HTTPException(
            status_code=403,
            detail="No tiene permiso para este establecimiento",
        ) from error

    except ProductoNoEncontrado as error:
        raise HTTPException(
            status_code=404,
            detail="Producto no encontrado o no editable",
        ) from error

    except ForeignKeyViolation as error:
        raise HTTPException(
            status_code=422,
            detail="Alguna referencia del catalogo no existe",
        ) from error

    except UniqueViolation as error:
        raise HTTPException(
            status_code=409,
            detail="Ya existe un registro con esos identificadores",
        ) from error

    except (SerializationFailure, DeadlockDetected) as error:
        raise HTTPException(
            status_code=503,
            detail="Conflicto transaccional temporal; intente nuevamente",
            headers={"Retry-After": "1"},
        ) from error


@router.post(
    "/productos",
    status_code=status.HTTP_201_CREATED,
    response_model=ProductoCreadoRespuesta,
)
def registrar_producto(
    solicitud: ProductoCrearSolicitud,
    servicio: ServicioDep,
    id_usuario: UsuarioDep,
) -> ProductoCreadoRespuesta:
    id_producto = ejecutar_operacion(
        lambda: servicio.registrar_producto(
            id_usuario=id_usuario,
            solicitud=solicitud,
        )
    )

    return ProductoCreadoRespuesta(
        id_producto=id_producto
    )


@router.put(
    "/establecimientos/{id_establecimiento}/productos/{id_producto}",
    status_code=status.HTTP_204_NO_CONTENT,
)
def editar_producto(
    id_establecimiento: UUID,
    id_producto: UUID,
    solicitud: ProductoEditarSolicitud,
    servicio: ServicioDep,
    id_usuario: UsuarioDep,
) -> Response:
    ejecutar_operacion(
        lambda: servicio.editar_producto(
            id_usuario=id_usuario,
            id_establecimiento=id_establecimiento,
            id_producto=id_producto,
            solicitud=solicitud,
        )
    )

    return Response(
        status_code=status.HTTP_204_NO_CONTENT
    )


@router.patch(
    "/establecimientos/{id_establecimiento}/productos/{id_producto}/menu",
    status_code=status.HTTP_204_NO_CONTENT,
)
def actualizar_menu(
    id_establecimiento: UUID,
    id_producto: UUID,
    solicitud: MenuActualizarSolicitud,
    servicio: ServicioDep,
    id_usuario: UsuarioDep,
) -> Response:
    ejecutar_operacion(
        lambda: servicio.modificar_menu(
            id_usuario=id_usuario,
            id_establecimiento=id_establecimiento,
            id_producto=id_producto,
            solicitud=solicitud,
        )
    )

    return Response(
        status_code=status.HTTP_204_NO_CONTENT
    )

@router.patch(
    "/pedidos/{id_pedido}/estado",
    response_model=EstadoPedidoRespuesta,
)
def actualizar_estado_pedido(
    id_pedido: UUID,
    solicitud: EstadoPedidoSolicitud,
    servicio: ServicioEstadosDep,
    id_usuario: UsuarioDep,
) -> EstadoPedidoRespuesta:
    try:
        pedido = servicio.cambiar_estado(
            id_usuario=id_usuario,
            id_pedido=id_pedido,
            nuevo_estado=solicitud.estado,
        )

    except PedidoNoEncontrado as error:
        raise HTTPException(
            status_code=404,
            detail="Pedido no encontrado",
        ) from error

    except PermisoDenegado as error:
        raise HTTPException(
            status_code=403,
            detail="No tiene permiso para gestionar este pedido",
        ) from error

    except TransicionPedidoInvalida as error:
        raise HTTPException(
            status_code=409,
            detail="Transicion de estado no permitida",
        ) from error

    except (SerializationFailure, DeadlockDetected) as error:
        raise HTTPException(
            status_code=503,
            detail="Conflicto transaccional temporal",
            headers={"Retry-After": "1"},
        ) from error

    return EstadoPedidoRespuesta(
        id_pedido=pedido.id_pedido,
        estado=pedido.estado,
    )
