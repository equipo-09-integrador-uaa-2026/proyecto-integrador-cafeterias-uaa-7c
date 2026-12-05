"""INT-04/INT-07: verificar conexiones distribuidas desde Windows o Docker.

Sin argumentos utiliza backend/.env.int04. Con --entorno utiliza exclusivamente
la configuracion del contenedor INT-07. No ejecuta escrituras de datos.
"""

import argparse
import os
import sys
from pathlib import Path

CONEXIONES = {
    "DATABASE_URL_N0": (0, "cafeterias_api"),
    "DATABASE_URL_AUTH": (0, "cafeterias_auth"),
    "DATABASE_URL_WRITE": (0, "cafeterias_writer"),
    "DATABASE_URL_REGISTRO": (0, "cafeterias_registro"),
    "DATABASE_URL_RESPONSABLES": (0, "cafeterias_responsables"),
    "DATABASE_URL_FOROS": (0, "cafeterias_foros"),
    "DATABASE_URL_FOROS_WRITE": (0, "cafeterias_foros_writer"),
    "DATABASE_URL_SYNC_N0": (0, "cafeterias_sync"),
}
for n in range(1, 4):
    for tipo, rol in (
        ("PEDIDOS", "cafeterias_pedidos"),
        ("WRITE", "cafeterias_writer"),
        ("INDICADORES", "cafeterias_indicadores"),
        ("SYNC", "cafeterias_sync"),
    ):
        CONEXIONES[f"DATABASE_URL_{tipo}_N{n}"] = (n, rol)

CA_DOCKER = "/run/int07/ca.crt"
CONSULTA = """
    SELECT current_database(), current_user, ssl, version, cipher,
           pg_is_in_recovery()
    FROM pg_stat_ssl
    WHERE pid = pg_backend_pid()
"""


class ErrorConfiguracion(ValueError):
    """Diagnostico sin datos privados."""


def cargar_configuracion(entorno, ruta):
    if entorno:
        valores = dict(os.environ)
    else:
        from dotenv import dotenv_values

        if not ruta.is_file():
            raise ErrorConfiguracion("No se encontro el archivo privado .env.int04")
        valores = dotenv_values(ruta, encoding="utf-8-sig", interpolate=False)
    if valores.get("CATALOGO_DATA_SOURCE") != "postgres_distribuido":
        raise ErrorConfiguracion("Se requiere CATALOGO_DATA_SOURCE=postgres_distribuido")
    if valores.get("PGSSLMODE") != "verify-full":
        raise ErrorConfiguracion("Se requiere PGSSLMODE=verify-full")
    ca = valores.get("PGSSLROOTCERT")
    if not ca or not Path(ca).is_file():
        raise ErrorConfiguracion("CA publica no disponible")
    if entorno and (ca != CA_DOCKER or valores.get("PGGSSENCMODE") != "disable"):
        raise ErrorConfiguracion("Configuracion TLS del contenedor incorrecta")
    if entorno and any(valores.get(k) for k in ("PGHOSTADDR", "PGSERVICE", "PGSERVICEFILE")):
        raise ErrorConfiguracion("Variables de conexion alternativas no autorizadas")
    return valores, str(Path(ca).resolve())


def verificar_dsn(variable, dsn, nodo, rol, ca, entorno):
    import psycopg
    from psycopg.conninfo import conninfo_to_dict

    print(f"\n{variable}")
    if not dsn:
        print("  ERROR: Variable no configurada")
        return False
    try:
        opciones = conninfo_to_dict(dsn)
        base = f"cafeterias_int_n{nodo}"
        if opciones.get("dbname") != base or opciones.get("user") != rol:
            raise ErrorConfiguracion("Base o rol de DSN incorrectos")
        if opciones.get("sslmode", "verify-full") != "verify-full":
            raise ErrorConfiguracion("DSN no exige verify-full")
        if opciones.get("sslrootcert") and Path(opciones["sslrootcert"]).resolve() != Path(ca):
            raise ErrorConfiguracion("CA del DSN diferente de la CA configurada")
        if opciones.get("hostaddr") or opciones.get("service"):
            raise ErrorConfiguracion("Destino alternativo no autorizado")
        if entorno:
            permitidas = {
                "host", "port", "user", "password", "dbname", "sslmode", "sslrootcert",
                "gssencmode", "connect_timeout", "application_name",
            }
            if set(opciones) - permitidas or not opciones.get("password"):
                raise ErrorConfiguracion("Opciones Docker no autorizadas")
            if opciones.get("host") != f"cafeterias-dat11-n{nodo}" or opciones.get("port") != "5432":
                raise ErrorConfiguracion("Host o puerto Docker incorrecto")
            if (opciones.get("sslmode") != "verify-full"
                    or opciones.get("sslrootcert") != CA_DOCKER
                    or opciones.get("gssencmode") != "disable"):
                raise ErrorConfiguracion("TLS explicito del DSN Docker incorrecto")

        # TLS obligatorio y timeout acotado para esta comprobacion. Una sola
        # consulta SELECT, sin promover replicas ni modificar configuraciones.
        with psycopg.connect(
            dsn, connect_timeout=5, sslmode="verify-full", sslrootcert=ca,
            gssencmode="disable",
        ) as conexion, conexion.cursor() as cursor:
            cursor.execute(CONSULTA)
            fila = cursor.fetchone()
            if fila is None:
                raise ErrorConfiguracion("No se encontro la sesion TLS")
            base_real, rol_real, ssl, version, cipher, recuperacion = fila
            if (base_real != base or rol_real != rol or ssl is not True
                    or version not in {"TLSv1.2", "TLSv1.3"} or not cipher
                    or recuperacion is not False):
                raise ErrorConfiguracion("Base, rol, TLS o estado primario incorrecto")
            print(f"  Base: {base_real}")
            print(f"  Rol: {rol_real}")
            print(f"  TLS: {ssl}")
            print(f"  Version TLS: {version}")
            print(f"  Cifrado: {cipher}")
            print("  Primario: True")
            print("  RESULTADO: OK")
            return True
    except ErrorConfiguracion as error:
        print(f"  ERROR: {error}")
    except (psycopg.Error, OSError, ValueError, KeyError) as error:
        # Nunca publicar mensajes del driver: pueden contener DSN o secretos.
        print(f"  ERROR: {type(error).__name__}")
    print("  RESULTADO: CONEXION FALLIDA")
    return False


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    modo = parser.add_mutually_exclusive_group()
    modo.add_argument("--entorno", action="store_true", help="Variables del contenedor INT-07")
    modo.add_argument("--env-file", type=Path, help="Ruta privada alternativa para Windows")
    args = parser.parse_args()
    ruta = args.env_file or Path(__file__).resolve().parents[1] / ".env.int04"
    try:
        valores, ca = cargar_configuracion(args.entorno, ruta)
        import psycopg  # noqa: F401 - comprobar dependencia antes de las conexiones
    except ErrorConfiguracion as error:
        print(f"ERROR: {error}", file=sys.stderr)
        return 1
    except (ImportError, OSError, ValueError):
        print("ERROR: dependencias o configuracion no disponibles", file=sys.stderr)
        return 1

    print("=" * 65)
    print("INT-04/INT-07 - CONEXIONES POSTGRESQL DISTRIBUIDAS")
    print("Origen:", "entorno Docker" if args.entorno else "archivo privado")
    correctas = sum(
        verificar_dsn(variable, valores.get(variable), nodo, rol, ca, args.entorno)
        for variable, (nodo, rol) in CONEXIONES.items()
    )
    # Alias central: probarlo aparte, sin cambiar el total historico de 20.
    alias = valores.get("DATABASE_URL")
    alias_ok = True
    if alias or args.entorno:
        alias_ok = verificar_dsn("DATABASE_URL (alias)", alias, 0, "cafeterias_api", ca, args.entorno)
    print("\n" + "=" * 65)
    print(f"CONEXIONES CORRECTAS: {correctas}/{len(CONEXIONES)}")
    print(f"CONEXIONES FALLIDAS: {len(CONEXIONES) - correctas}")
    print("ALIAS CENTRAL:", ("OK" if alias_ok else "ERROR") if alias or args.entorno else "OMITIDO")
    print("=" * 65)
    return 0 if correctas == len(CONEXIONES) and alias_ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
