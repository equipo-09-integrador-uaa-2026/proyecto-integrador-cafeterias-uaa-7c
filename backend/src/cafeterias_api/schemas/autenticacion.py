
"""Esquemas para el inicio de sesion."""

from uuid import UUID

from pydantic import (
    BaseModel,
    ConfigDict,
    Field,
    field_validator,
)

from cafeterias_api.security.tokens import (
    DURACION_TOKEN_SEGUNDOS,
)


class InicioSesionSolicitud(BaseModel):
    model_config = ConfigDict(extra="forbid")

    correo: str = Field(min_length=3, max_length=255)
    contrasena: str = Field(
        min_length=1,
        max_length=1024,
        repr=False,
    )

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
    expires_in: int = DURACION_TOKEN_SEGUNDOS

class PerfilUsuarioRespuesta(BaseModel):
    """Informacion publica de la propia cuenta."""

    id_usuario: UUID
    nombre: str
    roles: list[str]
    establecimientos: list[UUID]
