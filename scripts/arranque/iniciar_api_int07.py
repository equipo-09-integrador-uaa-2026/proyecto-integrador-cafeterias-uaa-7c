"""INT-07: validar configuracion privada e iniciar Uvicorn local.

No imprime credenciales ni modifica archivos .env. Se ejecuta en el entorno
virtual del proyecto; no inicia ni configura las bases de datos.
"""

import argparse
import os
from pathlib import Path
import sys


class ErrorConfiguracion(ValueError):
    """Diagnostico controlado sin valores privados."""


def preparar_configuracion(ruta: Path, puerto_flutter: int | None, host_flutter: str = "127.0.0.1") -> None:
    """Cargar solo la configuracion elegida y verificar sus requisitos."""
    from dotenv import dotenv_values
    from psycopg.conninfo import conninfo_to_dict

    if not ruta.is_file():
        raise ErrorConfiguracion("No existe el archivo de configuracion privada")
    valores = dotenv_values(ruta, encoding="utf-8-sig", interpolate=False)
    if valores.get("CATALOGO_DATA_SOURCE") != "postgres_distribuido":
        raise ErrorConfiguracion("CATALOGO_DATA_SOURCE debe ser postgres_distribuido")
    if valores.get("PGSSLMODE") != "verify-full":
        raise ErrorConfiguracion("PGSSLMODE debe ser verify-full")
    certificado = valores.get("PGSSLROOTCERT")
    if not certificado or not Path(certificado).is_file():
        raise ErrorConfiguracion("PGSSLROOTCERT no identifica un certificado CA existente")
    if not valores.get("CAFETERIAS_JWT_SECRET"):
        raise ErrorConfiguracion("Falta CAFETERIAS_JWT_SECRET")
    origenes = {
        valor.strip()
        for valor in (valores.get("CAFETERIAS_CORS_ORIGINS") or "").split(",")
    }
    if "*" in origenes:
        raise ErrorConfiguracion("CORS no admite origenes arbitrarios")
    if puerto_flutter is not None and f"http://{host_flutter}:{puerto_flutter}" not in origenes:
        raise ErrorConfiguracion("CORS no autoriza el origen Flutter Web configurado")

    esenciales = {"DATABASE_URL_N0": 0}
    esenciales.update({f"DATABASE_URL_PEDIDOS_N{n}": n for n in range(1, 4)})
    for variable, nodo in esenciales.items():
        if not valores.get(variable):
            raise ErrorConfiguracion(f"Falta {variable}")
        try:
            dsn = conninfo_to_dict(valores[variable])
        except Exception:
            raise ErrorConfiguracion(f"DSN invalido: {variable}") from None
        if dsn.get("dbname") != f"cafeterias_int_n{nodo}":
            raise ErrorConfiguracion(f"Base inesperada: {variable}")
    for variable, valor in valores.items():
        if variable.startswith("DATABASE_URL") and valor:
            try:
                dsn = conninfo_to_dict(valor)
            except Exception:
                raise ErrorConfiguracion(f"DSN invalido: {variable}") from None
            if dsn.get("sslmode", "verify-full") != "verify-full":
                raise ErrorConfiguracion(f"TLS incompatible: {variable}")
            if dsn.get("sslrootcert") and not Path(dsn["sslrootcert"]).is_file():
                raise ErrorConfiguracion(f"CA no encontrada: {variable}")

    # No heredar DSN, configuraciones PostgreSQL ni CORS de otra sesion.
    for clave in list(os.environ):
        if (
            clave.startswith(("DATABASE_URL", "PG", "CAFETERIAS_"))
            or clave == "CATALOGO_DATA_SOURCE"
        ):
            os.environ.pop(clave)
    os.environ.update({
        clave: valor for clave, valor in valores.items() if valor is not None
    })


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--env-file", type=Path, required=True)
    parser.add_argument("--port", type=int, default=8000)
    parser.add_argument("--flutter-port", type=int)
    parser.add_argument("--comprobar", action="store_true")
    parser.add_argument("--seguro", action="store_true")
    args = parser.parse_args()
    raiz = Path(__file__).resolve().parents[2]
    os.chdir(raiz)
    sys.path.insert(0, str(raiz / "backend" / "src"))
    try:
        preparar_configuracion(args.env_file.resolve(), args.flutter_port, "localhost" if args.seguro else "127.0.0.1")
        tls = {}
        if args.seguro:
            import ssl
            cert = raiz / "backend/generated/tls/localhost-cert.pem"
            key = raiz / "backend/generated/tls/localhost-key.pem"
            contexto = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
            contexto.load_cert_chain(cert, key)
            tls = {"ssl_certfile": str(cert), "ssl_keyfile": str(key)}
        import uvicorn
        from cafeterias_api.main import app
    except ImportError:
        print("ERROR: dependencias Python no disponibles", file=sys.stderr)
        return 1
    except ErrorConfiguracion as error:
        print(f"ERROR: {error}", file=sys.stderr)
        return 1
    except Exception:
        print("ERROR: no se pudo preparar FastAPI", file=sys.stderr)
        return 1
    if args.comprobar:
        print("OK: configuracion distribuida, TLS, CORS solicitado e importacion FastAPI")
        return 0
    uvicorn.run(app, host="127.0.0.1", port=args.port, **tls)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
