
"""Verificacion de identidad mediante tokens JWT firmados."""

import os
from typing import Annotated
from uuid import UUID

import jwt
from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from jwt.exceptions import InvalidTokenError

from cafeterias_api.security.auditoria import (
    EventoSeguridad,
    OperacionSeguridad,
    ResultadoSeguridad,
    registrar_evento,
)

ALGORITMO = "HS256"
EMISOR = "cafeterias-uaa-auth"
AUDIENCIA = "cafeterias-uaa-api"
DURACION_TOKEN_SEGUNDOS = 30 * 60

esquema_bearer = HTTPBearer(auto_error=False)


def obtener_clave_jwt() -> str:
    """Leer la clave privada desde el entorno, nunca desde Git."""

    clave = os.getenv("CAFETERIAS_JWT_SECRET")

    if not clave or len(clave.encode("utf-8")) < 32:
        raise RuntimeError(
            "CAFETERIAS_JWT_SECRET debe contener al menos 32 bytes"
        )

    return clave


def error_autenticacion() -> HTTPException:
    """Respuesta uniforme para credenciales ausentes o invalidas."""

    return HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Credenciales de autenticacion invalidas",
        headers={"WWW-Authenticate": "Bearer"},
    )


def registrar_autenticacion_rechazada() -> None:
    """Auditar credenciales ausentes o invalidas sin revelar tokens."""

    registrar_evento(
        EventoSeguridad.AUTENTICACION_RECHAZADA,
        ResultadoSeguridad.DENEGADO,
        operacion=OperacionSeguridad.AUTENTICACION,
        codigo_http=401,
    )


def obtener_usuario_autenticado(
    credenciales: Annotated[
        HTTPAuthorizationCredentials | None,
        Depends(esquema_bearer),
    ],
) -> UUID:
    """Extraer identidad solo despues de verificar el JWT."""

    if credenciales is None:
        registrar_autenticacion_rechazada()

        raise error_autenticacion()

    try:
        datos = jwt.decode(
            credenciales.credentials,
            obtener_clave_jwt(),
            algorithms=[ALGORITMO],
            audience=AUDIENCIA,
            issuer=EMISOR,
            options={
                "require": [
                    "sub",
                    "exp",
                    "iat",
                    "iss",
                    "aud",
                ]
            },
        )

        id_usuario = UUID(datos["sub"])

    except (InvalidTokenError, ValueError, TypeError, KeyError) as error:
        registrar_autenticacion_rechazada()

        raise error_autenticacion() from error

    return id_usuario
