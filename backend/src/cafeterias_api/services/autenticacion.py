
"""Servicio de inicio de sesion con Argon2 y JWT."""

from datetime import UTC, datetime, timedelta
from typing import Protocol
from uuid import UUID

import jwt
from pwdlib import PasswordHash
from pwdlib.exceptions import HashVerificationError, UnknownHashError

from cafeterias_api.security.tokens import (
    ALGORITMO,
    AUDIENCIA,
    EMISOR,
    obtener_clave_jwt,
)


class CredencialesInvalidas(Exception):
    """Correo o contrasena incorrectos."""


class RepositorioCredenciales(Protocol):
    def buscar_por_correo(
        self,
        correo: str,
    ) -> tuple[UUID, str] | None: ...


hash_contrasenas = PasswordHash.recommended()

# Hash valido utilizado para reducir diferencias de tiempo
# cuando un usuario no existe. No representa una cuenta.
HASH_SIMULADO = hash_contrasenas.hash(
    "contrasena-ficticia-sin-cuenta-asociada"
)


def verificar_contrasena(
    contrasena: str,
    hash_almacenado: str,
) -> bool:
    try:
        return hash_contrasenas.verify(
            contrasena,
            hash_almacenado,
        )
    except (UnknownHashError, HashVerificationError):
        return False


class ServicioAutenticacion:
    def __init__(
        self,
        repositorio: RepositorioCredenciales,
    ) -> None:
        self._repositorio = repositorio

    def iniciar_sesion(
        self,
        correo: str,
        contrasena: str,
    ) -> str:
        usuario = self._repositorio.buscar_por_correo(correo)

        if usuario is None:
            verificar_contrasena(contrasena, HASH_SIMULADO)
            raise CredencialesInvalidas(
                "Correo o contrasena incorrectos"
            )

        id_usuario, hash_almacenado = usuario

        if not verificar_contrasena(
            contrasena,
            hash_almacenado,
        ):
            # Mantener una comprobacion costosa cuando el
            # hash almacenado sea invalido o de demostracion.
            if not hash_almacenado.startswith("$argon2id$"):
                verificar_contrasena(contrasena, HASH_SIMULADO)

            raise CredencialesInvalidas(
                "Correo o contrasena incorrectos"
            )

        ahora = datetime.now(UTC)

        datos = {
            "sub": str(id_usuario),
            "iss": EMISOR,
            "aud": AUDIENCIA,
            "iat": ahora,
            "exp": ahora + timedelta(minutes=30),
        }

        return jwt.encode(
            datos,
            obtener_clave_jwt(),
            algorithm=ALGORITMO,
        )
