
"""Reglas de negocio para registrar consumidores."""

from typing import Protocol
from uuid import UUID

from psycopg.errors import ForeignKeyViolation, UniqueViolation

from cafeterias_api.services.autenticacion import hash_contrasenas


class CorreoYaRegistrado(Exception):
    """El correo ya pertenece a una cuenta."""


class CampusRegistroInvalido(Exception):
    """El campus indicado no existe."""


class RepositorioRegistro(Protocol):
    def crear_usuario(
        self,
        nombre: str,
        correo: str,
        password_hash: str,
        id_campus_origen: int | None,
    ) -> UUID: ...


class ServicioRegistro:
    """Registrar cuentas con rol general exclusivamente."""

    def __init__(self, repositorio: RepositorioRegistro) -> None:
        self._repositorio = repositorio

    def registrar(
        self,
        nombre: str,
        correo: str,
        contrasena: str,
        id_campus_origen: int | None,
    ) -> UUID:
        """Aplicar Argon2id antes de guardar la cuenta."""

        password_hash = hash_contrasenas.hash(contrasena)

        try:
            return self._repositorio.crear_usuario(
                nombre=nombre,
                correo=correo,
                password_hash=password_hash,
                id_campus_origen=id_campus_origen,
            )
        except UniqueViolation as error:
            raise CorreoYaRegistrado() from error
        except ForeignKeyViolation as error:
            restriccion = error.diag.constraint_name

            if restriccion == "usuario_id_campus_origen_fkey":
                raise CampusRegistroInvalido() from error

            raise
