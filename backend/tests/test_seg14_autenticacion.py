
"""Pruebas complementarias de autenticacion segura SEG-14."""

from datetime import UTC, datetime, timedelta
from unittest.mock import Mock
from uuid import UUID

import jwt
import pytest
from fastapi.testclient import TestClient
from psycopg.errors import ForeignKeyViolation

from cafeterias_api.dependencies import (
    crear_servicio_autenticacion,
    crear_servicio_perfil,
    crear_servicio_registro,
)
from cafeterias_api.domain.perfil import PerfilUsuario
from cafeterias_api.main import app
from cafeterias_api.schemas.autenticacion import InicioSesionSolicitud
from cafeterias_api.schemas.registro import RegistroUsuarioSolicitud
from cafeterias_api.security.tokens import (
    ALGORITMO,
    AUDIENCIA,
    DURACION_TOKEN_SEGUNDOS,
    EMISOR,
    obtener_clave_jwt,
)
from cafeterias_api.services.autenticacion import (
    ServicioAutenticacion,
    hash_contrasenas,
    verificar_contrasena,
)
from cafeterias_api.services.registro import ServicioRegistro

CLAVE_JWT_DEMO = (
    "clave-sintetica-exclusiva-pruebas-seg14-2026"
    "-validacion-algoritmos-hmac-seguridad"
)

CORREO_DEMO = "usuario.seg14@example.invalid"
CONTRASENA_DEMO = "FraseSeguraSintetica2026!"

USUARIO_DEMO = UUID(
    "30000000-0000-4000-8000-000000000145"
)

HASH_DEMO = hash_contrasenas.hash(
    CONTRASENA_DEMO
)


@pytest.fixture
def entorno(monkeypatch):
    """Preparar autenticacion sin modificar PostgreSQL."""

    monkeypatch.setenv(
        "CAFETERIAS_JWT_SECRET",
        CLAVE_JWT_DEMO,
    )

    repositorio = Mock()

    repositorio.buscar_por_correo.return_value = (
        USUARIO_DEMO,
        HASH_DEMO,
    )

    monkeypatch.setitem(
        app.dependency_overrides,
        crear_servicio_autenticacion,
        lambda: ServicioAutenticacion(repositorio),
    )

    with TestClient(app) as cliente:
        yield cliente, repositorio


def test_contrasena_protegida_con_argon2id():
    """Comprobar el algoritmo y la verificacion del hash."""

    hash_generado = hash_contrasenas.hash(
        CONTRASENA_DEMO
    )

    assert hash_generado.startswith("$argon2id$")
    assert hash_generado != CONTRASENA_DEMO
    assert CONTRASENA_DEMO not in hash_generado

    assert verificar_contrasena(
        CONTRASENA_DEMO,
        hash_generado,
    )


def test_argon2id_genera_salt_independiente():
    """La misma contrasena debe producir hashes distintos."""

    primer_hash = hash_contrasenas.hash(
        CONTRASENA_DEMO
    )

    segundo_hash = hash_contrasenas.hash(
        CONTRASENA_DEMO
    )

    assert primer_hash != segundo_hash

    salt_primero = primer_hash.split("$")[4]
    salt_segundo = segundo_hash.split("$")[4]

    assert salt_primero
    assert salt_segundo
    assert salt_primero != salt_segundo

    assert verificar_contrasena(
        CONTRASENA_DEMO,
        primer_hash,
    )

    assert verificar_contrasena(
        CONTRASENA_DEMO,
        segundo_hash,
    )


def test_argon2id_rechaza_contrasena_incorrecta():
    assert not verificar_contrasena(
        "ClaveIncorrectaDEMO",
        HASH_DEMO,
    )


def test_representacion_login_no_expone_contrasena():
    solicitud = InicioSesionSolicitud(
        correo=CORREO_DEMO,
        contrasena=CONTRASENA_DEMO,
    )

    assert CONTRASENA_DEMO not in repr(solicitud)
    assert CONTRASENA_DEMO not in str(solicitud)

    # La contrasena sigue disponible para autenticar.
    assert solicitud.contrasena == CONTRASENA_DEMO


def test_representacion_registro_no_expone_contrasena():
    solicitud = RegistroUsuarioSolicitud(
        nombre="Usuario sintetico SEG-14",
        correo=CORREO_DEMO,
        contrasena=CONTRASENA_DEMO,
    )

    assert CONTRASENA_DEMO not in repr(solicitud)
    assert CONTRASENA_DEMO not in str(solicitud)


@pytest.mark.parametrize(
    "longitud",
    [12, 128],
)
def test_limites_validos_contrasena_registro(longitud):
    contrasena = "A" * longitud

    solicitud = RegistroUsuarioSolicitud(
        nombre="Usuario sintetico",
        correo=CORREO_DEMO,
        contrasena=contrasena,
    )

    assert solicitud.contrasena == contrasena


def test_duracion_jwt_coincide_con_respuesta(entorno):
    cliente, _ = entorno

    respuesta = cliente.post(
        "/api/v1/auth/login",
        json={
            "correo": CORREO_DEMO,
            "contrasena": CONTRASENA_DEMO,
        },
    )

    assert respuesta.status_code == 200

    contenido = respuesta.json()

    datos = jwt.decode(
        contenido["access_token"],
        CLAVE_JWT_DEMO,
        algorithms=[ALGORITMO],
        issuer=EMISOR,
        audience=AUDIENCIA,
    )

    duracion_real = datos["exp"] - datos["iat"]

    assert duracion_real == DURACION_TOKEN_SEGUNDOS
    assert contenido["expires_in"] == duracion_real
    assert duracion_real == 1800

    assert datos["sub"] == str(USUARIO_DEMO)
    assert contenido["token_type"] == "bearer"

    assert respuesta.headers["cache-control"] == "no-store"
    assert respuesta.headers["pragma"] == "no-cache"


def test_respuestas_login_fallido_son_uniformes(entorno):
    cliente, repositorio = entorno

    incorrecta = cliente.post(
        "/api/v1/auth/login",
        json={
            "correo": CORREO_DEMO,
            "contrasena": "ClaveIncorrectaDEMO",
        },
    )

    repositorio.buscar_por_correo.return_value = None

    inexistente = cliente.post(
        "/api/v1/auth/login",
        json={
            "correo": "inexistente@example.invalid",
            "contrasena": CONTRASENA_DEMO,
        },
    )

    assert incorrecta.status_code == 401
    assert inexistente.status_code == 401

    assert incorrecta.json() == inexistente.json()

    assert incorrecta.json() == {
        "detail": "Credenciales incorrectas",
    }

    assert incorrecta.headers["www-authenticate"] == "Bearer"
    assert inexistente.headers["www-authenticate"] == "Bearer"

    assert "access_token" not in incorrecta.json()
    assert "access_token" not in inexistente.json()


def test_login_invalido_no_expone_credenciales(entorno):
    cliente, repositorio = entorno

    respuesta = cliente.post(
        "/api/v1/auth/login",
        json={
            "correo": CORREO_DEMO,
            "contrasena": CONTRASENA_DEMO,
            "roles": ["ADMIN_GENERAL"],
        },
    )

    assert respuesta.status_code == 422

    assert CONTRASENA_DEMO not in respuesta.text
    assert CORREO_DEMO not in respuesta.text

    for error in respuesta.json()["detail"]:
        assert "input" not in error
        assert "ctx" not in error

    repositorio.buscar_por_correo.assert_not_called()


def crear_jwt_seg14(
    *,
    clave=CLAVE_JWT_DEMO,
    algoritmo=ALGORITMO,
    omitir=None,
    **cambios,
):
    """Generar tokens sinteticos para pruebas controladas."""

    ahora = datetime.now(UTC)

    datos = {
        "sub": str(USUARIO_DEMO),
        "iss": EMISOR,
        "aud": AUDIENCIA,
        "iat": ahora,
        "exp": ahora + timedelta(
            seconds=DURACION_TOKEN_SEGUNDOS
        ),
    }

    datos.update(cambios)

    if omitir is not None:
        datos.pop(omitir, None)

    return jwt.encode(
        datos,
        clave,
        algorithm=algoritmo,
    )


@pytest.mark.parametrize(
    "clave",
    [
        "",
        "clave-corta",
        "a" * 31,
    ],
)


def test_rechazar_clave_jwt_insuficiente(
    monkeypatch,
    clave,
):
    monkeypatch.setenv(
        "CAFETERIAS_JWT_SECRET",
        clave,
    )

    with pytest.raises(
        RuntimeError,
        match="CAFETERIAS_JWT_SECRET",
    ):
        obtener_clave_jwt()


def test_aceptar_clave_jwt_longitud_minima(
    monkeypatch,
):
    clave = "a" * 32

    monkeypatch.setenv(
        "CAFETERIAS_JWT_SECRET",
        clave,
    )

    assert obtener_clave_jwt() == clave

def test_rechazar_jwt_firmado_con_otra_clave(
    entorno,
    monkeypatch,
):
    cliente, _ = entorno

    perfil = Mock()

    monkeypatch.setitem(
        app.dependency_overrides,
        crear_servicio_perfil,
        lambda: perfil,
    )

    token = crear_jwt_seg14(
        clave="otra-clave-sintetica-de-pruebas-seg14-2026",
    )

    respuesta = cliente.get(
        "/api/v1/auth/me",
        headers={
            "Authorization": f"Bearer {token}"
        },
    )

    assert respuesta.status_code == 401
    assert respuesta.headers["www-authenticate"] == "Bearer"
    assert token not in respuesta.text

    perfil.obtener.assert_not_called()


@pytest.mark.parametrize(
    "campo",
    ["sub", "iss", "aud", "iat", "exp"],
)
def test_rechazar_jwt_sin_campo_obligatorio(
    entorno,
    monkeypatch,
    campo,
):
    cliente, _ = entorno

    perfil = Mock()

    monkeypatch.setitem(
        app.dependency_overrides,
        crear_servicio_perfil,
        lambda: perfil,
    )

    token = crear_jwt_seg14(
        omitir=campo,
    )

    respuesta = cliente.get(
        "/api/v1/auth/me",
        headers={
            "Authorization": f"Bearer {token}"
        },
    )

    assert respuesta.status_code == 401
    assert respuesta.headers["www-authenticate"] == "Bearer"

    perfil.obtener.assert_not_called()


def test_rechazar_jwt_algoritmo_no_permitido(
    entorno,
    monkeypatch,
):
    cliente, _ = entorno

    perfil = Mock()

    monkeypatch.setitem(
        app.dependency_overrides,
        crear_servicio_perfil,
        lambda: perfil,
    )

    token = crear_jwt_seg14(
        algoritmo="HS512",
        clave=CLAVE_JWT_DEMO,
    )

    respuesta = cliente.get(
        "/api/v1/auth/me",
        headers={
            "Authorization": f"Bearer {token}"
        },
    )

    assert respuesta.status_code == 401

    perfil.obtener.assert_not_called()


def test_rechazar_jwt_emitido_en_el_futuro(
    entorno,
    monkeypatch,
):
    cliente, _ = entorno

    perfil = Mock()

    monkeypatch.setitem(
        app.dependency_overrides,
        crear_servicio_perfil,
        lambda: perfil,
    )

    ahora = datetime.now(UTC)

    token = crear_jwt_seg14(
        iat=ahora + timedelta(minutes=10),
        exp=ahora + timedelta(minutes=40),
    )

    respuesta = cliente.get(
        "/api/v1/auth/me",
        headers={
            "Authorization": f"Bearer {token}"
        },
    )

    assert respuesta.status_code == 401

    perfil.obtener.assert_not_called()


@pytest.mark.parametrize(
    "identificador, roles, establecimientos",
    [
        (
            "30000000-0000-4000-8000-000000000201",
            ("USUARIO_GENERAL",),
            (),
        ),
        (
            "30000000-0000-4000-8000-000000000202",
            (
                "USUARIO_GENERAL",
                "ADMIN_ESTABLECIMIENTO",
            ),
            (
                UUID(
                    "20000000-0000-4000-8000-000000000201"
                ),
            ),
        ),
        (
            "30000000-0000-4000-8000-000000000203",
            (
                "USUARIO_GENERAL",
                "ADMIN_GENERAL",
            ),
            (),
        ),
    ],
    ids=[
        "usuario-general",
        "responsable-establecimiento",
        "administrador-general",
    ],
)
def test_inicio_sesion_por_tipo_usuario(
    entorno,
    monkeypatch,
    identificador,
    roles,
    establecimientos,
):
    cliente, repositorio = entorno

    id_usuario = UUID(identificador)

    repositorio.buscar_por_correo.return_value = (
        id_usuario,
        HASH_DEMO,
    )

    servicio_perfil = Mock()

    servicio_perfil.obtener.return_value = PerfilUsuario(
        id_usuario=id_usuario,
        nombre="Cuenta sintetica SEG-14",
        roles=roles,
        establecimientos=establecimientos,
    )

    monkeypatch.setitem(
        app.dependency_overrides,
        crear_servicio_perfil,
        lambda: servicio_perfil,
    )

    login = cliente.post(
        "/api/v1/auth/login",
        json={
            "correo": CORREO_DEMO,
            "contrasena": CONTRASENA_DEMO,
        },
    )

    assert login.status_code == 200
    assert login.json()["token_type"] == "bearer"
    assert login.json()["expires_in"] == 1800

    token = login.json()["access_token"]

    datos = jwt.decode(
        token,
        CLAVE_JWT_DEMO,
        algorithms=[ALGORITMO],
        issuer=EMISOR,
        audience=AUDIENCIA,
    )

    assert datos["sub"] == str(id_usuario)

    # El JWT acredita identidad, no concede roles.
    assert "roles" not in datos
    assert "contrasena" not in datos
    assert "password_hash" not in datos

    respuesta = cliente.get(
        "/api/v1/auth/me",
        headers={
            "Authorization": f"Bearer {token}"
        },
    )

    assert respuesta.status_code == 200

    perfil = respuesta.json()

    assert perfil["id_usuario"] == str(id_usuario)
    assert perfil["roles"] == list(roles)

    assert perfil["establecimientos"] == [
        str(establecimiento)
        for establecimiento in establecimientos
    ]

    assert respuesta.headers["cache-control"] == "no-store"

    assert CONTRASENA_DEMO not in respuesta.text
    assert HASH_DEMO not in respuesta.text
    assert token not in respuesta.text

    servicio_perfil.obtener.assert_called_once_with(
        id_usuario
    )


class RestriccionCampusSimulada(ForeignKeyViolation):
    """Simular el diagnostico de una FK de PostgreSQL."""

    @property
    def diag(self):
        return Mock(
            constraint_name="usuario_id_campus_origen_fkey"
        )


def test_registro_rechaza_campus_inexistente(
    monkeypatch,
):
    repositorio = Mock()

    repositorio.crear_usuario.side_effect = (
        RestriccionCampusSimulada(
            "Detalle interno sintetico"
        )
    )

    monkeypatch.setitem(
        app.dependency_overrides,
        crear_servicio_registro,
        lambda: ServicioRegistro(repositorio),
    )

    with TestClient(app) as cliente:
        respuesta = cliente.post(
            "/api/v1/auth/registro",
            json={
                "nombre": "Usuario sintetico",
                "correo": CORREO_DEMO,
                "contrasena": CONTRASENA_DEMO,
                "id_campus_origen": 9999,
            },
        )

    assert respuesta.status_code == 422

    assert respuesta.json() == {
        "detail": "El campus indicado no existe"
    }

    assert CONTRASENA_DEMO not in respuesta.text
    assert "Detalle interno sintetico" not in respuesta.text


def test_registro_no_oculta_restriccion_inesperada():
    repositorio = Mock()

    repositorio.crear_usuario.side_effect = (
        ForeignKeyViolation(
            "Restriccion inesperada"
        )
    )

    servicio = ServicioRegistro(repositorio)

    with pytest.raises(ForeignKeyViolation):
        servicio.registrar(
            nombre="Usuario sintetico",
            correo=CORREO_DEMO,
            contrasena=CONTRASENA_DEMO,
            id_campus_origen=1,
        )
