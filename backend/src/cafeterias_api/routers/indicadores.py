"""Ruta protegida de indicadores de pedidos para el gestor Flutter."""

from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, Response
from psycopg import OperationalError
from psycopg.errors import InsufficientPrivilege

from cafeterias_api.dependencies import crear_servicio_indicadores
from cafeterias_api.domain.excepciones import PermisoDenegado
from cafeterias_api.schemas.indicadores import IndicadoresRespuesta
from cafeterias_api.security.tokens import obtener_usuario_autenticado
from cafeterias_api.services.indicadores import ServicioIndicadores

router = APIRouter(prefix="/api/v1/admin/establecimientos", tags=["Indicadores"])

UsuarioDep = Annotated[UUID, Depends(obtener_usuario_autenticado)]
ServicioDep = Annotated[ServicioIndicadores, Depends(crear_servicio_indicadores)]


@router.get(
    "/{id_establecimiento}/indicadores",
    response_model=IndicadoresRespuesta,
    responses={
        401: {"description": "JWT ausente o invalido"},
        403: {"description": "No administra el establecimiento"},
        422: {"description": "Identificador invalido"},
        503: {"description": "Base de datos o privilegios no disponibles"},
    },
)
def obtener_indicadores(
    id_establecimiento: UUID,
    id_actor: UsuarioDep,
    servicio: ServicioDep,
    respuesta: Response,
) -> IndicadoresRespuesta:
    respuesta.headers["Cache-Control"] = "private, no-store"
    try:
        resultado = servicio.obtener(
            id_actor=id_actor,
            id_establecimiento=id_establecimiento,
        )
    except PermisoDenegado as error:
        raise HTTPException(
            status_code=403,
            detail="No tiene permiso sobre este establecimiento",
        ) from error
    except (OperationalError, InsufficientPrivilege) as error:
        raise HTTPException(
            status_code=503,
            detail="Servicio de indicadores temporalmente no disponible",
            headers={"Retry-After": "1"},
        ) from error

    return IndicadoresRespuesta.model_validate(resultado)
