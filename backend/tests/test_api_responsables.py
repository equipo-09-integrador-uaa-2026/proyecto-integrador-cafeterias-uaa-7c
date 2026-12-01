
"""Pruebas HTTP de administracion de responsables - Issue #124."""

from datetime import UTC, datetime, timedelta
from unittest.mock import Mock
from uuid import UUID

import jwt
import pytest
from fastapi.testclient import TestClient
from psycopg import OperationalError
from psycopg.errors import (
    CheckViolation,
    InsufficientPrivilege,
    InvalidParameterValue,
    NoDataFound,
    SerializationFailure,
    UniqueViolation,
)

from cafeterias_api.dependencies import crear_servicio_responsables
from cafeterias_api.main import app
from cafeterias_api.security.tokens import AUDIENCIA, EMISOR
from cafeterias_api.services.responsables import ServicioResponsables

CLAVE = "clave-de-pruebas-issue-124-administracion-1234567890"
ACTOR = UUID("30000000-0000-4000-8000-000000000888")
USUARIO = UUID("30000000-0000-4000-8000-000000000101")
ESTABLECIMIENTO = UUID(
    "20000000-0000-4000-8000-000000000101"
)

BASE = "/api/v1/admin"
RUTA_USUARIOS = f"{BASE}/usuarios"
RUTA_RESPONSABLES = (
    f"{BASE}/establecimientos/{ESTABLECIMIENTO}/administradores"
)

USUARIO_DATOS = {
    "id_usuario": USUARIO,
    "nombre": "Usuario DEMO",
    "correo": "usuario@example.invalid",
}

RESPONSABLE_DATOS = {
    **USUARIO_DATOS,
    "id_establecimiento": ESTABLECIMIENTO,
}


def crear_token(
    *,
    id_usuario: UUID = ACTOR,
    clave: str = CLAVE,
) -> str:
    ahora = datetime.now(UTC)

    return jwt.encode(
        {
            "sub": str(id_usuario),
            "iss": EMISOR,
            "aud": AUDIENCIA,
            "iat": ahora,
            "exp": ahora + timedelta(minutes=5),
        },
        clave,
        algorithm="HS256",
    )


def cabeceras() -> dict[str, str]:
    return {
        "Authorization": f"Bearer {crear_token()}",
    }


@pytest.fixture
def entorno(monkeypatch):
    monkeypatch.setenv("CAFETERIAS_JWT_SECRET", CLAVE)

    servicio = Mock(spec=ServicioResponsables)
    servicio.buscar_usuario.return_value = USUARIO_DATOS
    servicio.listar_responsables.return_value = [
        RESPONSABLE_DATOS
    ]
    servicio.asignar_responsable.return_value = (
        RESPONSABLE_DATOS
    )
    servicio.revocar_responsable.return_value = None

    app.dependency_overrides[crear_servicio_responsables] = (
        lambda: servicio
    )

    try:
        yield TestClient(app), servicio
    finally:
        app.dependency_overrides.pop(
            crear_servicio_responsables,
            None,
        )


def test_buscar_usuario_autorizado(entorno):
    cliente, servicio = entorno

    respuesta = cliente.get(
        RUTA_USUARIOS,
        headers=cabeceras(),
        params={"correo": "usuario@example.invalid"},
    )

    assert respuesta.status_code == 200
    assert respuesta.json() == {
        "id_usuario": str(USUARIO),
        "nombre": "Usuario DEMO",
        "correo": "usuario@example.invalid",
    }

    servicio.buscar_usuario.assert_called_once_with(
        id_actor=ACTOR,
        correo="usuario@example.invalid",
    )

    assert "password_hash" not in respuesta.text


def test_buscar_usuario_no_encontrado(entorno):
    cliente, servicio = entorno
    servicio.buscar_usuario.return_value = None

    respuesta = cliente.get(
        RUTA_USUARIOS,
        headers=cabeceras(),
        params={"correo": "ausente@example.invalid"},
    )

    assert respuesta.status_code == 404


def test_listar_responsables(entorno):
    cliente, servicio = entorno

    respuesta = cliente.get(
        RUTA_RESPONSABLES,
        headers=cabeceras(),
    )

    assert respuesta.status_code == 200
    assert respuesta.json() == [
        {
            "id_usuario": str(USUARIO),
            "nombre": "Usuario DEMO",
            "correo": "usuario@example.invalid",
            "id_establecimiento": str(ESTABLECIMIENTO),
        }
    ]

    servicio.listar_responsables.assert_called_once_with(
        id_actor=ACTOR,
        id_establecimiento=ESTABLECIMIENTO,
    )


def test_listar_responsables_vacio(entorno):
    cliente, servicio = entorno
    servicio.listar_responsables.return_value = []

    respuesta = cliente.get(
        RUTA_RESPONSABLES,
        headers=cabeceras(),
    )

    assert respuesta.status_code == 200
    assert respuesta.json() == []


def test_asignar_responsable(entorno):
    cliente, servicio = entorno

    respuesta = cliente.post(
        RUTA_RESPONSABLES,
        headers=cabeceras(),
        json={"id_usuario": str(USUARIO)},
    )

    assert respuesta.status_code == 201
    assert respuesta.json()["id_usuario"] == str(USUARIO)
    assert respuesta.json()["id_establecimiento"] == str(
        ESTABLECIMIENTO
    )

    servicio.asignar_responsable.assert_called_once_with(
        id_actor=ACTOR,
        id_usuario=USUARIO,
        id_establecimiento=ESTABLECIMIENTO,
    )


def test_revocar_responsable(entorno):
    cliente, servicio = entorno

    respuesta = cliente.delete(
        f"{RUTA_RESPONSABLES}/{USUARIO}",
        headers=cabeceras(),
    )

    assert respuesta.status_code == 204
    assert respuesta.content == b""

    servicio.revocar_responsable.assert_called_once_with(
        id_actor=ACTOR,
        id_usuario=USUARIO,
        id_establecimiento=ESTABLECIMIENTO,
    )


@pytest.mark.parametrize(
    "metodo,ruta,cuerpo",
    [
        ("GET", f"{BASE}/usuarios?correo=usuario@example.invalid", None),
        ("GET", RUTA_RESPONSABLES, None),
        ("POST", RUTA_RESPONSABLES, {"id_usuario": str(USUARIO)}),
        ("DELETE", f"{RUTA_RESPONSABLES}/{USUARIO}", None),
    ],
)
def test_exigir_autenticacion(
    entorno,
    metodo,
    ruta,
    cuerpo,
):
    cliente, servicio = entorno

    respuesta = cliente.request(
        metodo,
        ruta,
        json=cuerpo,
    )

    assert respuesta.status_code == 401
    servicio.buscar_usuario.assert_not_called()
    servicio.listar_responsables.assert_not_called()
    servicio.asignar_responsable.assert_not_called()
    servicio.revocar_responsable.assert_not_called()


def test_rechazar_jwt_invalido(entorno):
    cliente, servicio = entorno

    respuesta = cliente.post(
        RUTA_RESPONSABLES,
        headers={
            "Authorization": (
                f"Bearer {crear_token(clave='clave-equivocada-de-pruebas-1234567890')}"
            )
        },
        json={"id_usuario": str(USUARIO)},
    )

    assert respuesta.status_code == 401
    servicio.asignar_responsable.assert_not_called()


@pytest.mark.parametrize(
    "metodo,ruta,cuerpo,nombre_operacion",
    [
        (
            "GET",
            f"{BASE}/usuarios?correo=usuario@example.invalid",
            None,
            "buscar_usuario",
        ),
        (
            "GET",
            RUTA_RESPONSABLES,
            None,
            "listar_responsables",
        ),
        (
            "POST",
            RUTA_RESPONSABLES,
            {"id_usuario": str(USUARIO)},
            "asignar_responsable",
        ),
        (
            "DELETE",
            f"{RUTA_RESPONSABLES}/{USUARIO}",
            None,
            "revocar_responsable",
        ),
    ],
)
def test_rechazar_usuario_sin_rol_admin(
    entorno,
    metodo,
    ruta,
    cuerpo,
    nombre_operacion,
):
    cliente, servicio = entorno

    getattr(
        servicio,
        nombre_operacion,
    ).side_effect = InsufficientPrivilege(
        "Permiso SQL rechazado"
    )

    respuesta = cliente.request(
        metodo,
        ruta,
        headers=cabeceras(),
        json=cuerpo,
    )

    assert respuesta.status_code == 403
    assert respuesta.json()["detail"] == (
        "Se requiere el rol ADMIN_GENERAL"
    )
    assert "Permiso SQL" not in respuesta.text


def test_rechazar_asignacion_duplicada(entorno):
    cliente, servicio = entorno

    servicio.asignar_responsable.side_effect = UniqueViolation(
        "Duplicado privado de PostgreSQL"
    )

    respuesta = cliente.post(
        RUTA_RESPONSABLES,
        headers=cabeceras(),
        json={"id_usuario": str(USUARIO)},
    )

    assert respuesta.status_code == 409
    assert "Duplicado privado" not in respuesta.text


def test_rechazar_cuarto_responsable(entorno):
    cliente, servicio = entorno

    servicio.asignar_responsable.side_effect = CheckViolation(
        "Limite de tres administradores"
    )

    respuesta = cliente.post(
        RUTA_RESPONSABLES,
        headers=cabeceras(),
        json={"id_usuario": str(USUARIO)},
    )

    assert respuesta.status_code == 409


def test_rechazar_usuario_inexistente(entorno):
    cliente, servicio = entorno

    servicio.asignar_responsable.side_effect = NoDataFound(
        "Usuario no encontrado"
    )

    respuesta = cliente.post(
        RUTA_RESPONSABLES,
        headers=cabeceras(),
        json={"id_usuario": str(USUARIO)},
    )

    assert respuesta.status_code == 404


def test_rechazar_referencia_invalida(entorno):
    cliente, servicio = entorno

    servicio.asignar_responsable.side_effect = (
        InvalidParameterValue("Operacion invalida")
    )

    respuesta = cliente.post(
        RUTA_RESPONSABLES,
        headers=cabeceras(),
        json={"id_usuario": str(USUARIO)},
    )

    assert respuesta.status_code == 422


def test_rechazar_revocacion_inexistente(entorno):
    cliente, servicio = entorno

    servicio.revocar_responsable.side_effect = NoDataFound(
        "Asignacion inexistente"
    )

    respuesta = cliente.delete(
        f"{RUTA_RESPONSABLES}/{USUARIO}",
        headers=cabeceras(),
    )

    assert respuesta.status_code == 404


@pytest.mark.parametrize(
    "cuerpo",
    [
        {"id_usuario": "no-es-uuid"},
        {"id_usuario": str(USUARIO), "id_rol": 3},
        {"id_usuario": str(USUARIO), "asignado_por": str(ACTOR)},
        {},
    ],
)
def test_validar_cuerpo_asignacion(entorno, cuerpo):
    cliente, servicio = entorno

    respuesta = cliente.post(
        RUTA_RESPONSABLES,
        headers=cabeceras(),
        json=cuerpo,
    )

    assert respuesta.status_code == 422
    servicio.asignar_responsable.assert_not_called()


def test_rechazar_uuid_establecimiento_invalido(entorno):
    cliente, servicio = entorno

    respuesta = cliente.post(
        f"{BASE}/establecimientos/no-es-uuid/administradores",
        headers=cabeceras(),
        json={"id_usuario": str(USUARIO)},
    )

    assert respuesta.status_code == 422
    servicio.asignar_responsable.assert_not_called()


def test_conflicto_transaccional(entorno):
    cliente, servicio = entorno

    servicio.asignar_responsable.side_effect = (
        SerializationFailure("Conflicto privado")
    )

    respuesta = cliente.post(
        RUTA_RESPONSABLES,
        headers=cabeceras(),
        json={"id_usuario": str(USUARIO)},
    )

    assert respuesta.status_code == 503
    assert respuesta.headers["retry-after"] == "1"
    assert "Conflicto privado" not in respuesta.text


def test_conexion_postgresql_no_disponible(entorno):
    cliente, servicio = entorno

    servicio.listar_responsables.side_effect = (
        OperationalError("Conexion no disponible")
    )

    respuesta = cliente.get(
        RUTA_RESPONSABLES,
        headers=cabeceras(),
    )

    assert respuesta.status_code == 503
    assert "Conexion no disponible" not in respuesta.text


def test_endpoints_publicados_en_openapi(entorno):
    cliente, _ = entorno

    respuesta = cliente.get("/openapi.json")

    assert respuesta.status_code == 200

    rutas = respuesta.json()["paths"]

    ruta_usuarios = "/api/v1/admin/usuarios"

    ruta_responsables = (
        "/api/v1/admin/establecimientos/"
        "{id_establecimiento}/administradores"
    )

    ruta_revocacion = (
        f"{ruta_responsables}/{{id_usuario}}"
    )

    assert "get" in rutas[ruta_usuarios]

    assert "get" in rutas[ruta_responsables]
    assert "post" in rutas[ruta_responsables]

    assert "delete" in rutas[ruta_revocacion]
