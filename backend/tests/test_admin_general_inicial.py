
"""Pruebas del administrador general inicial (Issue #124)."""

from unittest.mock import MagicMock, Mock
from uuid import UUID

import pytest
from pwdlib import PasswordHash

from scripts import crear_admin_general_inicial as admin

ID_ADMIN = UUID("30000000-0000-4000-8000-000000000888")
CORREO = "admin.inicial@example.invalid"
CONTRASENA = "UnaClaveDePruebaMuyLarga2026!"


def datos_validos():
    return {
        "nombre": "Administrador DEMO",
        "correo": CORREO,
        "contrasena": CONTRASENA,
        "confirmacion": CONTRASENA,
    }


def test_validacion_correcta():
    admin.validar_datos(**datos_validos())


@pytest.mark.parametrize(
    "cambios",
    [
        {"nombre": "   "},
        {"nombre": "A" * 151},
        {"correo": "correo-sin-arroba"},
        {"correo": "admin@example.com"},
        {"contrasena": "corta", "confirmacion": "corta"},
        {
            "contrasena": "A" * 129,
            "confirmacion": "A" * 129,
        },
        {"confirmacion": "ContrasenaDistinta123!"},
        {
            "contrasena": "ClaveSegura123456!\x00",
            "confirmacion": "ClaveSegura123456!\x00",
        },
    ],
)
def test_validaciones_rechazan_datos_invalidos(cambios):
    datos = datos_validos()
    datos.update(cambios)

    with pytest.raises(ValueError):
        admin.validar_datos(**datos)


@pytest.fixture
def postgres_simulado(monkeypatch):
    """Sustituir la conexion real por objetos simulados."""

    conexion = MagicMock()
    cursor = MagicMock()

    conexion.__enter__.return_value = conexion
    conexion.cursor.return_value.__enter__.return_value = cursor
    conexion.info.host = "127.0.0.1"

    cursor.fetchone.side_effect = [
        ("cafeterias_uaa_dev", "postgres"),
        (False,),
        (False,),
        (ID_ADMIN,),
    ]

    conectar = Mock(return_value=conexion)

    monkeypatch.setattr(
        admin.psycopg,
        "connect",
        conectar,
    )

    return conexion, cursor, conectar


def crear_cuenta_simulada():
    return admin.crear_admin_general(
        dsn="conexion-simulada",
        nombre="Administrador DEMO",
        correo=CORREO,
        contrasena=CONTRASENA,
    )


def test_creacion_correcta(postgres_simulado):
    conexion, cursor, conectar = postgres_simulado

    resultado = crear_cuenta_simulada()

    assert resultado == str(ID_ADMIN)
    conectar.assert_called_once_with("conexion-simulada")

    consultas = [
        llamada.args[0]
        for llamada in cursor.execute.call_args_list
    ]

    assert any(
        "pg_advisory_xact_lock" in consulta
        for consulta in consultas
    )

    assert any(
        "INSERT INTO public.usuario" in consulta
        for consulta in consultas
    )

    insercion = cursor.execute.call_args_list[-1]

    nombre, correo, password_hash = insercion.args[1]

    assert nombre == "Administrador DEMO"
    assert correo == CORREO
    assert password_hash != CONTRASENA
    assert password_hash.startswith("$argon2id$")

    assert PasswordHash.recommended().verify(
        CONTRASENA,
        password_hash,
    )

    assert cursor.executemany.call_count == 2

    asignaciones = cursor.executemany.call_args_list[0]
    assert asignaciones.args[1] == [
        (ID_ADMIN, 1),
        (ID_ADMIN, 3),
    ]

    historial = cursor.executemany.call_args_list[1]
    assert historial.args[1] == [
        (ID_ADMIN, 1),
        (ID_ADMIN, 3),
    ]

    assert conexion.__exit__.call_args.args[0] is None


def test_rechazar_otro_administrador(postgres_simulado):
    _, cursor, _ = postgres_simulado

    cursor.fetchone.side_effect = [
        ("cafeterias_uaa_dev", "postgres"),
        (True,),
    ]

    with pytest.raises(RuntimeError, match="Ya existe"):
        crear_cuenta_simulada()

    cursor.executemany.assert_not_called()


def test_rechazar_correo_duplicado(postgres_simulado):
    _, cursor, _ = postgres_simulado

    cursor.fetchone.side_effect = [
        ("cafeterias_uaa_dev", "postgres"),
        (False,),
        (True,),
    ]

    with pytest.raises(RuntimeError, match="correo ya existe"):
        crear_cuenta_simulada()

    cursor.executemany.assert_not_called()


def test_rechazar_base_incorrecta(postgres_simulado):
    _, cursor, _ = postgres_simulado

    cursor.fetchone.side_effect = [
        ("otra_base", "postgres"),
    ]

    with pytest.raises(RuntimeError, match="cafeterias_uaa_dev"):
        crear_cuenta_simulada()

    cursor.executemany.assert_not_called()


def test_rechazar_usuario_sql_no_autorizado(postgres_simulado):
    _, cursor, _ = postgres_simulado

    cursor.fetchone.side_effect = [
        ("cafeterias_uaa_dev", "cafeterias_registro"),
    ]

    with pytest.raises(RuntimeError, match="postgres"):
        crear_cuenta_simulada()

    cursor.executemany.assert_not_called()


def test_rechazar_host_remoto(postgres_simulado):
    conexion, cursor, _ = postgres_simulado

    conexion.info.host = "servidor-remoto"

    with pytest.raises(RuntimeError, match="local"):
        crear_cuenta_simulada()

    cursor.execute.assert_not_called()


def test_error_durante_asignacion_de_roles(postgres_simulado):
    conexion, cursor, _ = postgres_simulado

    cursor.executemany.side_effect = [
        None,
        RuntimeError("Fallo simulado del historial"),
    ]

    with pytest.raises(RuntimeError, match="Fallo simulado"):
        crear_cuenta_simulada()

    # El administrador de contexto recibe la excepcion
    # y debe abortar la transaccion.
    assert conexion.__exit__.call_args.args[0] is RuntimeError
