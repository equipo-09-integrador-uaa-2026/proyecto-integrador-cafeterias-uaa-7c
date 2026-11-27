
"""Crear usuario de pruebas exclusivamente en la BD local."""

import argparse
import os
from getpass import getpass
from uuid import UUID

import psycopg
from psycopg.errors import UniqueViolation
from pwdlib import PasswordHash

ESTABLECIMIENTO_DEMO = UUID(
    "20000000-0000-4000-8000-000000000101"
)


def main() -> None:
    parser = argparse.ArgumentParser()

    parser.add_argument(
        "--gestor",
        action="store_true",
        help="Asignar tambien gestion del establecimiento DEMO",
    )

    argumentos = parser.parse_args()

    dsn = os.environ.get("DATABASE_URL_SETUP")

    if not dsn:
        raise RuntimeError(
            "Configure DATABASE_URL_SETUP solo para esta ejecucion"
        )

    nombre = input("Nombre ficticio: ").strip()
    correo = input("Correo de pruebas: ").strip().lower()

    if not nombre or len(nombre) > 150:
        raise ValueError("Nombre de prueba invalido")

    if not correo.endswith("@example.invalid"):
        raise ValueError(
            "Utilice un correo ficticio terminado en @example.invalid"
        )

    contrasena = getpass("Contrasena de pruebas: ")
    confirmacion = getpass("Confirmar contrasena: ")

    if contrasena != confirmacion:
        raise ValueError("Las contrasenas no coinciden")

    if len(contrasena) < 12:
        raise ValueError(
            "La contrasena debe tener al menos 12 caracteres"
        )

    hash_contrasena = PasswordHash.recommended().hash(
        contrasena
    )

    try:
        with psycopg.connect(dsn) as conexion, conexion.cursor() as cursor:
            cursor.execute("SELECT current_database()")

            if cursor.fetchone()[0] != "cafeterias_uaa_dev":
                raise RuntimeError(
                    "El script solo permite cafeterias_uaa_dev"
                )

            if argumentos.gestor:
                cursor.execute(
                    """
                        SELECT 1
                        FROM establecimiento
                        WHERE id_establecimiento = %s
                          AND activo = TRUE
                        """,
                    (ESTABLECIMIENTO_DEMO,),
                )

                if cursor.fetchone() is None:
                    raise RuntimeError(
                        "No existe el establecimiento DEMO"
                    )

            cursor.execute(
                """
                    INSERT INTO usuario (
                        nombre,
                        correo,
                        password_hash
                    )
                    VALUES (%s, %s, %s)
                    RETURNING id_usuario
                    """,
                (nombre, correo, hash_contrasena),
            )

            id_usuario = cursor.fetchone()[0]

            cursor.execute(
                """
                    INSERT INTO usuario_rol (
                        id_usuario,
                        id_rol
                    )
                    VALUES (%s, 1)
                    """,
                (id_usuario,),
            )

            if argumentos.gestor:
                cursor.execute(
                    """
                        INSERT INTO usuario_rol (
                            id_usuario,
                            id_rol
                        )
                        VALUES (%s, 2)
                        """,
                    (id_usuario,),
                )

                cursor.execute(
                    """
                        INSERT INTO usuario_establecimiento (
                            id_usuario,
                            id_establecimiento
                        )
                        VALUES (%s, %s)
                        """,
                    (id_usuario, ESTABLECIMIENTO_DEMO),
                )

        print("OK: usuario local de pruebas creado")
        print(f"ID: {id_usuario}")
        print(f"Correo: {correo}")
        print(
            "Rol: gestor DEMO"
            if argumentos.gestor
            else "Rol: usuario general"
        )

    except UniqueViolation as error:
        raise SystemExit(
            "El correo ya existe. No se modifico la cuenta."
        ) from error


if __name__ == "__main__":
    main()
