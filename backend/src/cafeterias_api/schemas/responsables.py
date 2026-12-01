
"""Esquemas para administrar responsables de establecimientos.

Issue #124.
"""

from uuid import UUID

from pydantic import BaseModel, ConfigDict


class AsignarResponsableSolicitud(BaseModel):
    """Datos permitidos para asignar un responsable."""

    model_config = ConfigDict(extra="forbid")

    id_usuario: UUID


class UsuarioAdministrableRespuesta(BaseModel):
    """Datos publicos minimos de un usuario registrado."""

    model_config = ConfigDict(extra="forbid")

    id_usuario: UUID
    nombre: str
    correo: str


class ResponsableEstablecimientoRespuesta(
    UsuarioAdministrableRespuesta
):
    """Responsable asociado a un establecimiento."""

    id_establecimiento: UUID
