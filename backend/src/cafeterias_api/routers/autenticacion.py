
"""Endpoints de autenticacion."""

from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, Response

from cafeterias_api.dependencies import crear_servicio_autenticacion, crear_servicio_perfil
from cafeterias_api.schemas.autenticacion import (
    InicioSesionSolicitud,
    PerfilUsuarioRespuesta,
    TokenRespuesta,
)
from cafeterias_api.security.auditoria import (
    EventoSeguridad,
    OperacionSeguridad,
    ResultadoSeguridad,
    registrar_evento,
    registrar_operacion_fallida,
)
from cafeterias_api.security.tokens import (
    error_autenticacion,
    obtener_usuario_autenticado,
)
from cafeterias_api.services.autenticacion import (
    CredencialesInvalidas,
    ServicioAutenticacion,
)
from cafeterias_api.services.perfil import ServicioPerfil

router = APIRouter(
    prefix="/api/v1/auth",
    tags=["Autenticacion"],
)

ServicioDep = Annotated[
    ServicioAutenticacion,
    Depends(crear_servicio_autenticacion),
]

PerfilDep = Annotated[
    ServicioPerfil,
    Depends(crear_servicio_perfil),
]

UsuarioDep = Annotated[
    UUID,
    Depends(obtener_usuario_autenticado),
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


@router.get(
    "/me",
    response_model=PerfilUsuarioRespuesta,
    responses={
        401: {
            "description": "Autenticacion requerida"
        }
    },
)
def obtener_mi_perfil(
    respuesta: Response,
    id_usuario: UsuarioDep,
    servicio: PerfilDep,
) -> PerfilUsuarioRespuesta:
    respuesta.headers["Cache-Control"] = "no-store"
    respuesta.headers["Pragma"] = "no-cache"

    operacion = OperacionSeguridad.CONSULTAR_PERFIL

    perfil = servicio.obtener(id_usuario)

    if perfil is None:
        registrar_operacion_fallida(
            operacion,
            None,
            401,
        )

        raise error_autenticacion()

    resultado = PerfilUsuarioRespuesta(
        id_usuario=perfil.id_usuario,
        nombre=perfil.nombre,
        roles=list(perfil.roles),
        establecimientos=list(perfil.establecimientos),
    )

    registrar_evento(
        EventoSeguridad.PERFIL_CONSULTADO,
        ResultadoSeguridad.EXITOSO,
        operacion=operacion,
        id_usuario=id_usuario,
        codigo_http=200,
    )

    return resultado
