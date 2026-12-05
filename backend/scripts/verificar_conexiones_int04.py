"""INT-04 - Verificacion de conexiones PostgreSQL distribuidas."""

import os
from pathlib import Path

import psycopg

ruta = Path(__file__).resolve().parents[1] / ".env.int04"

if not ruta.is_file():
    raise SystemExit("No se encontro .env.int04")

# Cargar variables sin dependencias adicionales.
for linea in ruta.read_text(encoding="utf-8-sig").splitlines():
    linea = linea.strip()

    if not linea or linea.startswith("#"):
        continue

    clave, separador, valor = linea.partition("=")

    if separador:
        os.environ[clave.strip()] = valor.strip()

conexiones = {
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
    conexiones.update({
        f"DATABASE_URL_PEDIDOS_N{n}": (n, "cafeterias_pedidos"),
        f"DATABASE_URL_WRITE_N{n}": (n, "cafeterias_writer"),
        f"DATABASE_URL_INDICADORES_N{n}": (n, "cafeterias_indicadores"),
        f"DATABASE_URL_SYNC_N{n}": (n, "cafeterias_sync"),
    })

correctas = 0

print("=" * 65)
print("INT-04 - CONEXIONES POSTGRESQL DISTRIBUIDAS")
print("=" * 65)

for variable, (nodo, rol_esperado) in conexiones.items():

    dsn = os.getenv(variable)

    print(f"\n{variable}")

    if not dsn:
        print("  ERROR: Variable no configurada")
        continue

    try:
        with psycopg.connect(
            dsn,
            connect_timeout=5,
            sslmode="verify-full",
            sslrootcert=os.environ["PGSSLROOTCERT"],
        ) as conexion:

            with conexion.cursor() as cursor:
                cursor.execute("""
                    SELECT
                        current_database(),
                        current_user,
                        ssl,
                        version,
                        cipher
                    FROM pg_stat_ssl
                    WHERE pid = pg_backend_pid()
                """)

                base, rol, ssl, version, cipher = cursor.fetchone()

                base_esperada = f"cafeterias_int_n{nodo}"

                print(f"  Base: {base}")
                print(f"  Rol: {rol}")
                print(f"  TLS: {ssl}")
                print(f"  Version TLS: {version}")
                print(f"  Cifrado: {cipher}")

                if (
                    base == base_esperada
                    and rol == rol_esperado
                    and ssl
                ):
                    print("  RESULTADO: OK")
                    correctas += 1
                else:
                    print("  RESULTADO: INCORRECTO")

    except Exception as error:
        print(f"  ERROR: {type(error).__name__}")
        print(f"  DETALLE: {error}")

print("\n" + "=" * 65)
print(f"CONEXIONES CORRECTAS: {correctas}/{len(conexiones)}")
print(f"CONEXIONES FALLIDAS: {len(conexiones) - correctas}")
print("=" * 65)

raise SystemExit(0 if correctas == len(conexiones) else 1)