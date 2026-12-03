
"""Verificacion no destructiva de conexiones PostgreSQL."""

import json
import os

import psycopg
from psycopg.conninfo import conninfo_to_dict

CONEXIONES = {
    "DATABASE_URL": "cafeterias_api",
    "DATABASE_URL_AUTH": "cafeterias_auth",
    "DATABASE_URL_WRITE": "cafeterias_writer",
    "DATABASE_URL_PEDIDOS": "cafeterias_pedidos",
    "DATABASE_URL_REGISTRO": "cafeterias_registro",
    "DATABASE_URL_FOROS": "cafeterias_foros",
    "DATABASE_URL_FOROS_WRITE": "cafeterias_foros_writer",
    "DATABASE_URL_RESPONSABLES": "cafeterias_responsables",
    "DATABASE_URL_INDICADORES": "cafeterias_indicadores",
}


def verificar_conexion(variable, rol_esperado):
    """Consultar identidad y TLS sin mostrar credenciales."""

    resultado = {
        "variable": variable,
        "rol_esperado": rol_esperado,
    }

    dsn = os.getenv(variable)

    if not dsn:
        resultado["estado"] = "NO_CONFIGURADA"
        return resultado

    try:
        parametros = conninfo_to_dict(dsn)

        resultado["sslmode_declarado"] = parametros.get(
            "sslmode",
            os.getenv("PGSSLMODE", "NO_EXPLICITO"),
        )

        with psycopg.connect(
            dsn,
            connect_timeout=5,
        ) as conexion:
            conexion.execute(
                "SET TRANSACTION READ ONLY"
            )

            fila = conexion.execute(
                """
                SELECT current_user,
                       current_database(),
                       ssl,
                       version,
                       cipher,
                       bits
                FROM pg_stat_ssl
                WHERE pid = pg_backend_pid()
                """
            ).fetchone()

            if fila is None:
                resultado["estado"] = "SIN_METRICAS_TLS"
                return resultado

            usuario, base, ssl, version, cipher, bits = fila

            resultado.update(
                {
                    "estado": "CONECTADA",
                    "usuario": usuario,
                    "base": base,
                    "rol_correcto": usuario == rol_esperado,
                    "tls": ssl,
                    "protocolo": version,
                    "cifrado": cipher,
                    "bits": bits,
                }
            )

    except (psycopg.Error, ValueError) as error:
        resultado.update(
            {
                "estado": "ERROR_CONEXION",
                "tipo_error": type(error).__name__,
                "sqlstate": getattr(error, "sqlstate", None),
            }
        )

    return resultado


def main():
    """Presentar exclusivamente resultados sanitizados."""

    resultados = [
        verificar_conexion(variable, rol)
        for variable, rol in CONEXIONES.items()
    ]

    resumen = {
        "total": len(resultados),
        "conectadas": sum(
            r["estado"] == "CONECTADA"
            for r in resultados
        ),
        "roles_correctos": sum(
            r.get("rol_correcto") is True
            for r in resultados
        ),
        "con_tls": sum(
            r.get("tls") is True
            for r in resultados
        ),
        "sin_tls": sum(
            r.get("tls") is False
            for r in resultados
        ),
        "resultados": resultados,
    }

    print(
        json.dumps(
            resumen,
            indent=4,
            ensure_ascii=True,
        )
    )


if __name__ == "__main__":
    main()
