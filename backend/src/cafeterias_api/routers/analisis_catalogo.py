"""Analisis global, privado y regenerado con datos del catalogo actual."""

from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, Response
from psycopg import OperationalError
from psycopg.errors import InsufficientPrivilege

from cafeterias_api.dependencies import crear_servicio_analisis_catalogo
from cafeterias_api.domain.excepciones import PermisoDenegado
from cafeterias_api.schemas.analisis_catalogo import AnalisisCatalogoRespuesta
from cafeterias_api.security.tokens import obtener_usuario_autenticado
from cafeterias_api.services.analisis_catalogo import ServicioAnalisisCatalogo

router = APIRouter(prefix="/api/v1/admin", tags=["Analisis del catalogo"])
ActorDep = Annotated[UUID, Depends(obtener_usuario_autenticado)]
ServicioDep = Annotated[
    ServicioAnalisisCatalogo,
    Depends(crear_servicio_analisis_catalogo),
]


@router.get(
    "/analisis-catalogo",
    response_model=AnalisisCatalogoRespuesta,
    responses={
        401: {"description": "JWT ausente o invalido"},
        403: {"description": "Se requiere ADMIN_GENERAL"},
        503: {"description": "Catalogo temporalmente no disponible"},
    },
)
def obtener_analisis_catalogo(
    id_actor: ActorDep,
    servicio: ServicioDep,
    respuesta: Response,
) -> AnalisisCatalogoRespuesta:
    """Extraer datos con permisos SQL y devolver tres PNG en base64."""
    respuesta.headers["Cache-Control"] = "private, no-store"
    try:
        datos = servicio.obtener(id_actor=id_actor)
    except PermisoDenegado as error:
        raise HTTPException(
            status_code=403,
            detail="Se requiere ADMIN_GENERAL",
        ) from error
    except (OperationalError, InsufficientPrivilege, ValueError) as error:
        raise HTTPException(
            status_code=503,
            detail="Analisis del catalogo temporalmente no disponible",
            headers={"Retry-After": "1"},
        ) from error

    return AnalisisCatalogoRespuesta.model_validate(datos)
