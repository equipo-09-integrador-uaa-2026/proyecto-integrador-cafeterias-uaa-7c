
"""Esquemas para el inicio de sesion."""

from uuid import UUID

from pydantic import (
    BaseModel,
    ConfigDict,
    Field,
    field_validator,
)


class InicioSesionSolicitud(BaseModel):
    model_config = ConfigDict(extra="forbid")

    correo: str = Field(min_length=3, max_length=255)
    contrasena: str = Field(min_length=1, max_length=1024)

    @field_validator("correo")
    @classmethod
    def normalizar_correo(cls, valor: str) -> str:
        correo = valor.strip().lower()

        if "@" not in correo or correo.startswith("@"):
            raise ValueError("Correo invalido")

        return correo


class TokenRespuesta(BaseModel):
    access_token: str
    token_type: str = "bearer"
    expires_in: int = 1800

class PerfilUsuarioRespuesta(BaseModel):
    """Informacion publica de la propia cuenta."""

    id_usuario: UUID
    nombre: str
    roles: list[str]
    establecimientos: list[UUID]
