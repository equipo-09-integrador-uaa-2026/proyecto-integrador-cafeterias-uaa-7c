"""API de consulta de pedidos de un establecimiento para el gestor."""

from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, Query, Response
from psycopg import OperationalError
from psycopg.errors import InsufficientPrivilege

from cafeterias_api.dependencies import crear_servicio_pedidos_gestor
from cafeterias_api.domain.excepciones import PermisoDenegado
from cafeterias_api.schemas.pedidos_gestor import PedidoGestorRespuesta
from cafeterias_api.security.tokens import obtener_usuario_autenticado
from cafeterias_api.services.pedidos_gestor import ServicioPedidosGestor

router = APIRouter(
    prefix="/api/v1/admin/establecimientos",
    tags=["Pedidos del gestor"],
)

UsuarioDep = Annotated[UUID, Depends(obtener_usuario_autenticado)]
ServicioDep = Annotated[ServicioPedidosGestor, Depends(crear_servicio_pedidos_gestor)]


@router.get(
    "/{id_establecimiento}/pedidos",
    response_model=list[PedidoGestorRespuesta],
    responses={
        401: {"description": "JWT ausente o invalido"},
        403: {"description": "Sin permisos sobre el establecimiento"},
        422: {"description": "UUID o paginacion invalidos"},
        503: {"description": "PostgreSQL temporalmente no disponible"},
    },
)
def listar_pedidos_establecimiento(
    id_establecimiento: UUID,
    id_actor: UsuarioDep,
    servicio: ServicioDep,
    respuesta: Response,
    limite: Annotated[int, Query(ge=1, le=100)] = 50,
    desplazamiento: Annotated[int, Query(ge=0)] = 0,
) -> list[PedidoGestorRespuesta]:
    respuesta.headers["Cache-Control"] = "private, no-store"

    try:
        pedidos = servicio.listar(
            id_actor=id_actor,
            id_establecimiento=id_establecimiento,
            limite=limite,
            desplazamiento=desplazamiento,
        )
    except PermisoDenegado as error:
        raise HTTPException(
            status_code=403,
            detail="No tiene permiso sobre este establecimiento",
        ) from error
    except (OperationalError, InsufficientPrivilege) as error:
        raise HTTPException(
            status_code=503,
            detail="Consulta de pedidos temporalmente no disponible",
            headers={"Retry-After": "1"},
        ) from error

    return [PedidoGestorRespuesta.model_validate(pedido) for pedido in pedidos]
