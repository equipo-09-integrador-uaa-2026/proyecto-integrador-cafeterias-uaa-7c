
"""Endpoints de autenticacion."""

from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Response

from cafeterias_api.dependencies import crear_servicio_autenticacion
from cafeterias_api.schemas.autenticacion import (
    InicioSesionSolicitud,
    TokenRespuesta,
)
from cafeterias_api.services.autenticacion import (
    CredencialesInvalidas,
    ServicioAutenticacion,
)

router = APIRouter(
    prefix="/api/v1/auth",
    tags=["Autenticacion"],
)

ServicioDep = Annotated[
    ServicioAutenticacion,
    Depends(crear_servicio_autenticacion),
]


@router.post(
    "/login",
    response_model=TokenRespuesta,
    responses={
        401: {
            "description": "Credenciales incorrectas"
        }
    },
)
def iniciar_sesion(
    solicitud: InicioSesionSolicitud,
    respuesta: Response,
    servicio: ServicioDep,
) -> TokenRespuesta:
    respuesta.headers["Cache-Control"] = "no-store"
    respuesta.headers["Pragma"] = "no-cache"

    try:
        token = servicio.iniciar_sesion(
            correo=solicitud.correo,
            contrasena=solicitud.contrasena,
        )
    except CredencialesInvalidas as error:
        raise HTTPException(
            status_code=401,
            detail="Credenciales incorrectas",
            headers={"WWW-Authenticate": "Bearer"},
        ) from error

    return TokenRespuesta(access_token=token)
