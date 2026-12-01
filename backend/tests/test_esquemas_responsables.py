
"""Pruebas de esquemas de responsables - Issue #124."""

from uuid import UUID

import pytest
from pydantic import ValidationError

from cafeterias_api.schemas.responsables import (
    AsignarResponsableSolicitud,
    ResponsableEstablecimientoRespuesta,
    UsuarioAdministrableRespuesta,
)

USUARIO = UUID("30000000-0000-4000-8000-000000000101")
ESTABLECIMIENTO = UUID(
    "20000000-0000-4000-8000-000000000101"
)


def test_aceptar_uuid_valido():
    solicitud = AsignarResponsableSolicitud(
        id_usuario=str(USUARIO)
    )

    assert solicitud.id_usuario == USUARIO


def test_rechazar_uuid_invalido():
    with pytest.raises(ValidationError):
        AsignarResponsableSolicitud(
            id_usuario="usuario-invalido"
        )


@pytest.mark.parametrize(
    "campo, valor",
    [
        ("id_rol", 3),
        ("asignado_por", str(USUARIO)),
        ("password_hash", "hash-falso"),
    ],
)
def test_rechazar_campos_no_permitidos(campo, valor):
    datos = {
        "id_usuario": str(USUARIO),
        campo: valor,
    }

    with pytest.raises(ValidationError):
        AsignarResponsableSolicitud.model_validate(datos)


def test_respuestas_contienen_datos_minimos():
    usuario = UsuarioAdministrableRespuesta(
        id_usuario=USUARIO,
        nombre="Usuario DEMO",
        correo="usuario@example.invalid",
    )

    responsable = ResponsableEstablecimientoRespuesta(
        id_usuario=USUARIO,
        nombre="Usuario DEMO",
        correo="usuario@example.invalid",
        id_establecimiento=ESTABLECIMIENTO,
    )

    assert usuario.id_usuario == USUARIO
    assert responsable.id_establecimiento == ESTABLECIMIENTO

    datos = responsable.model_dump(mode="json")

    assert "password_hash" not in datos
    assert "contrasena" not in datos
    assert "id_rol" not in datos
