"""Comprobar restricciones TLS de PostgreSQL sin modificar datos."""

import os

import psycopg

VARIABLES = (
    "DATABASE_URL",
    "DATABASE_URL_AUTH",
    "DATABASE_URL_WRITE",
    "DATABASE_URL_PEDIDOS",
    "DATABASE_URL_REGISTRO",
    "DATABASE_URL_FOROS",
    "DATABASE_URL_FOROS_WRITE",
    "DATABASE_URL_RESPONSABLES",
    "DATABASE_URL_INDICADORES",
)


def probar_tls(variable: str) -> bool:
    """Verificar una conexion cifrada y autenticada."""

    try:
        with psycopg.connect(
            os.environ[variable],
            connect_timeout=5,
            sslmode="verify-full",
            gssencmode="disable",
            sslrootcert=os.environ["PGSSLROOTCERT"],
        ) as conexion:
            fila = conexion.execute(
                """
                SELECT ssl
                FROM pg_stat_ssl
                WHERE pid = pg_backend_pid()
                """
            ).fetchone()

            return fila is not None and fila[0] is True

    except (psycopg.Error, KeyError):
        return False


def probar_sin_tls(variable: str) -> bool:
    """Comprobar rechazo explicito de conexiones sin TLS."""

    try:
        with psycopg.connect(
            os.environ[variable],
            connect_timeout=5,
            sslmode="disable",
            gssencmode="disable",
        ):
            return False

    except psycopg.OperationalError as error:
        mensaje = str(error).lower()

        return (
            "pg_hba.conf" in mensaje
            and (
                "reject" in mensaje
                or "rechaz" in mensaje
            )
        )

    except (psycopg.Error, KeyError):
        return False


def probar_identidad_incorrecta() -> bool:
    """Comprobar la validacion del nombre del servidor."""

    try:
        dsn = os.environ["DATABASE_URL"]

        with psycopg.connect(
            dsn,
            connect_timeout=5,
            sslmode="verify-full",
            gssencmode="disable",
            sslrootcert=os.environ["PGSSLROOTCERT"],
        ) as conexion:
            direccion = conexion.info.hostaddr

        # Se conserva la misma direccion IP del servidor.
        # Solo se modifica el nombre que debe verificar TLS.

        with psycopg.connect(
            dsn,
            host="identidad-incorrecta.seg31.invalid",
            hostaddr=direccion,
            connect_timeout=5,
            sslmode="verify-full",
            gssencmode="disable",
            sslrootcert=os.environ["PGSSLROOTCERT"],
        ):
            return False

    except psycopg.OperationalError as error:
        mensaje = str(error).lower()

        return (
            "does not match host name" in mensaje
            or "hostname mismatch" in mensaje
            or (
                "certificado" in mensaje
                and "no coincide" in mensaje
            )
        )

    except (psycopg.Error, KeyError):
        return False


def main() -> int:
    """Ejecutar y resumir las comprobaciones."""

    resultados = []

    for variable in VARIABLES:
        permitido = probar_tls(variable)

        resultados.append(permitido)

        print(
            f"[{'PASS' if permitido else 'FAIL'}] "
            f"{variable}: conexion TLS verificada"
        )

        denegado = probar_sin_tls(variable)

        resultados.append(denegado)

        print(
            f"[{'PASS' if denegado else 'FAIL'}] "
            f"{variable}: rechazo sin TLS"
        )

    identidad = probar_identidad_incorrecta()

    resultados.append(identidad)

    print(
        f"[{'PASS' if identidad else 'FAIL'}] "
        "Certificado con identidad incorrecta rechazado"
    )

    print(f"Resultado: {sum(resultados)}/{len(resultados)}")

    return 0 if all(resultados) else 1


if __name__ == "__main__":
    raise SystemExit(main())