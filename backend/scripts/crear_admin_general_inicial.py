
"""Crear la primera cuenta ADMIN_GENERAL en PostgreSQL local.

Issue #124. Uso exclusivo en cafeterias_uaa_dev.
No ejecutar durante el arranque normal de FastAPI.
"""

import os
from getpass import getpass

import psycopg
from psycopg.errors import UniqueViolation
from pwdlib import PasswordHash

BASE_PERMITIDA = "cafeterias_uaa_dev"
HOSTS_PERMITIDOS = {"127.0.0.1", "localhost", "::1"}


def validar_datos(
    nombre: str,
    correo: str,
    contrasena: str,
    confirmacion: str,
) -> None:
    """Revisar los datos antes de insertar la cuenta."""

    if not nombre.strip() or len(nombre.strip()) > 150:
        raise ValueError("Nombre de administrador invalido")
    if (
        correo.count("@") != 1
        or not correo.endswith("@example.invalid")
        or correo.startswith("@")
        or len(correo) > 255
    ):
        raise ValueError(
            "Utilice un correo ficticio terminado en @example.invalid"
        )

    if contrasena != confirmacion:
        raise ValueError("Las contrasenas no coinciden")

    if not 16 <= len(contrasena) <= 128:
        raise ValueError(
            "La contrasena debe tener entre 16 y 128 caracteres"
        )

    if (
        not contrasena.strip()
        or any(ord(caracter) < 32 for caracter in contrasena)
    ):
        raise ValueError("La contrasena contiene caracteres invalidos")


def crear_admin_general(
    dsn: str,
    nombre: str,
    correo: str,
    contrasena: str,
) -> str:
    """Crear una cuenta inicial y sus roles atomicamente."""

    with psycopg.connect(dsn) as conexion, conexion.cursor() as cursor:
        if conexion.info.host not in HOSTS_PERMITIDOS:
            raise RuntimeError(
                "Solo se permite una conexion PostgreSQL local"
            )

        cursor.execute(
            "SELECT current_database(), current_user"
        )
        base, usuario_sql = cursor.fetchone()

        if base != BASE_PERMITIDA:
            raise RuntimeError(
                "La inicializacion solo se permite en "
                "cafeterias_uaa_dev"
            )

        if usuario_sql != "postgres":
            raise RuntimeError(
                "Se requiere la cuenta administrativa local postgres"
            )

        # Evita que dos ejecuciones simultaneas de este
        # procedimiento creen administradores duplicados.
        cursor.execute(
            "SELECT pg_advisory_xact_lock(%s, %s)",
            (2026, 124),
        )

        # Los administradores DEMO con login deshabilitado
        # no cuentan como administradores inicializados.
        cursor.execute(
            """
                SELECT EXISTS (
                    SELECT 1
                    FROM public.usuario AS u
                    JOIN public.usuario_rol AS ur
                      ON ur.id_usuario = u.id_usuario
                    WHERE ur.id_rol = 3
                      AND u.password_hash LIKE '$argon2id$%'
                )
                """
        )

        if cursor.fetchone()[0]:
            raise RuntimeError(
                "Ya existe un administrador general "
                "con credenciales Argon2id. "
                "No se creo otra cuenta."
            )

        cursor.execute(
            """
                SELECT EXISTS (
                    SELECT 1
                    FROM public.usuario
                    WHERE LOWER(correo) = LOWER(%s)
                )
                """,
            (correo,),
        )

        if cursor.fetchone()[0]:
            raise RuntimeError(
                "El correo ya existe. No se modifico la cuenta."
            )

        password_hash = PasswordHash.recommended().hash(
            contrasena
        )

        cursor.execute(
            """
                INSERT INTO public.usuario (
                    nombre,
                    correo,
                    password_hash
                )
                VALUES (%s, %s, %s)
                RETURNING id_usuario
                """,
            (nombre, correo, password_hash),
        )

        id_usuario = cursor.fetchone()[0]

        # El administrador conserva las funciones generales.
        cursor.executemany(
            """
                INSERT INTO public.usuario_rol (
                    id_usuario,
                    id_rol
                )
                VALUES (%s, %s)
                """,
            [
                (id_usuario, 1),
                (id_usuario, 3),
            ],
        )

        # Registrar las asignaciones iniciales.
        cursor.executemany(
            """
                INSERT INTO public.historial_roles (
                    id_usuario,
                    id_rol,
                    accion
                )
                VALUES (%s, %s, 'ASIGNADO')
                """,
            [
                (id_usuario, 1),
                (id_usuario, 3),
            ],
        )

    return str(id_usuario)


def main() -> None:
    dsn = os.environ.get("DATABASE_URL_SETUP")

    if not dsn:
        raise SystemExit(
            "Configure DATABASE_URL_SETUP para la inicializacion local"
        )

    print("Inicializacion de ADMIN_GENERAL - Issue #124")
    print("Base permitida: cafeterias_uaa_dev")
    print("No se utilizaran contrasenas predeterminadas.")

    nombre = " ".join(
        input("Nombre ficticio del administrador: ").split()
    )
    correo = input(
        "Correo ficticio del administrador: "
    ).strip().lower()

    contrasena = getpass(
        "Contrasena inicial del administrador: "
    )
    confirmacion = getpass("Confirmar contrasena: ")

    try:
        validar_datos(
            nombre,
            correo,
            contrasena,
            confirmacion,
        )

        id_usuario = crear_admin_general(
            dsn,
            nombre,
            correo,
            contrasena,
        )

    except UniqueViolation as error:
        raise SystemExit(
            "El correo ya existe. No se creo la cuenta."
        ) from error
    except (ValueError, RuntimeError) as error:
        raise SystemExit(str(error)) from error

    print("ADMINISTRADOR GENERAL CREADO CORRECTAMENTE")
    print(f"ID: {id_usuario}")
    print(f"Correo: {correo}")
    print("Roles: USUARIO_GENERAL y ADMIN_GENERAL")
    print("La contrasena no se muestra ni se almacena en Git.")


if __name__ == "__main__":
    main()
