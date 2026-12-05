"""INT-07: preparar un env privado Docker desde INT-04, sin iniciar servicios."""

import argparse
import json
import os
from pathlib import Path
import sys
import tempfile
from urllib.parse import parse_qsl, quote, unquote, urlencode, urlsplit, urlunsplit

from dotenv import dotenv_values


RAIZ = Path(__file__).resolve().parents[2]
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
        ("PEDIDOS", "cafeterias_pedidos"), ("WRITE", "cafeterias_writer"),
        ("INDICADORES", "cafeterias_indicadores"), ("SYNC", "cafeterias_sync"),
    ):
        CONEXIONES[f"DATABASE_URL_{tipo}_N{n}"] = (n, rol)

CA_DOCKER = "/run/int07/ca.crt"


class ErrorConfiguracion(ValueError):
    """Error sin datos privados."""


def ruta_local(valor: str, raiz: Path) -> Path:
    ruta = Path(valor).expanduser()
    return (ruta if ruta.is_absolute() else raiz / ruta).resolve()


def transformar_dsn(variable: str, valor: str, nodo: int, rol: str,
                    ca: Path, raiz: Path) -> str:
    """Aceptar URI PostgreSQL de INT-04, validar identidad y cambiar destino."""
    try:
        uri = urlsplit(valor)
        host = uri.hostname
        puerto = uri.port
        usuario = unquote(uri.username or "")
        clave = unquote(uri.password or "")
        opciones = parse_qsl(uri.query, keep_blank_values=True, strict_parsing=True)
    except (ValueError, UnicodeError):
        raise ErrorConfiguracion(f"URI invalida: {variable}") from None
    destino = f"cafeterias-dat11-n{nodo}"
    if (uri.scheme not in {"postgresql", "postgres"} or uri.fragment
            or not clave or usuario != rol
            or unquote(uri.path) != f"/cafeterias_int_n{nodo}"):
        raise ErrorConfiguracion(f"URI, rol o base incorrectos: {variable}")
    if not ((host in {"localhost", "127.0.0.1", "::1"} and puerto == 5433 + nodo)
            or (host in {destino, f"n{nodo}"} and puerto == 5432)):
        raise ErrorConfiguracion(f"Host o puerto inesperado: {variable}")
    permitidas = {"sslmode", "sslrootcert", "gssencmode", "connect_timeout", "application_name"}
    if len(dict(opciones)) != len(opciones) or any(k not in permitidas for k, _ in opciones):
        raise ErrorConfiguracion(f"Opciones URI no admitidas: {variable}")
    opciones = dict(opciones)
    if opciones.get("sslmode", "verify-full") != "verify-full":
        raise ErrorConfiguracion(f"TLS incompatible: {variable}")
    if "sslrootcert" in opciones and ruta_local(opciones["sslrootcert"], raiz) != ca:
        raise ErrorConfiguracion(f"CA diferente de la configuracion central: {variable}")
    opciones.update(sslmode="verify-full", sslrootcert=CA_DOCKER,
                    gssencmode="disable", connect_timeout="5")
    # Reconstruir userinfo mediante percent-encoding; no mostrar nunca la URI.
    netloc = f"{quote(usuario, safe='')}:{quote(clave, safe='')}@{destino}:5432"
    return urlunsplit(("postgresql", netloc, uri.path, urlencode(opciones), ""))


def preparar(origen: Path, raiz: Path) -> tuple[dict[str, str], Path, Path]:
    if not origen.is_file():
        raise ErrorConfiguracion("No existe backend/.env.int04")
    valores = dotenv_values(origen, encoding="utf-8-sig", interpolate=False)
    if valores.get("CATALOGO_DATA_SOURCE") != "postgres_distribuido":
        raise ErrorConfiguracion("Se requiere CATALOGO_DATA_SOURCE=postgres_distribuido")
    if valores.get("PGSSLMODE") != "verify-full":
        raise ErrorConfiguracion("Se requiere PGSSLMODE=verify-full")
    if not valores.get("PGSSLROOTCERT"):
        raise ErrorConfiguracion("Falta PGSSLROOTCERT")
    ca = ruta_local(valores["PGSSLROOTCERT"], raiz)
    if not ca.is_file():
        raise ErrorConfiguracion("La CA publica configurada no existe")
    contenido_ca = ca.read_bytes()
    if b"-----BEGIN CERTIFICATE-----" not in contenido_ca or b"PRIVATE KEY" in contenido_ca:
        raise ErrorConfiguracion("PGSSLROOTCERT debe contener solo certificados publicos PEM")
    imagenes = ruta_local(valores.get("CAFETERIAS_UPLOAD_DIR") or
                          "backend/uploads/productos", raiz)
    if not imagenes.is_dir():
        raise ErrorConfiguracion("No existe el directorio de imagenes; revisar antes de crearlo")
    if not valores.get("CAFETERIAS_JWT_SECRET"):
        raise ErrorConfiguracion("Falta CAFETERIAS_JWT_SECRET")
    cors = {s.strip() for s in (valores.get("CAFETERIAS_CORS_ORIGINS") or "").split(",")}
    if "*" in cors or "http://127.0.0.1:8081" not in cors:
        raise ErrorConfiguracion("CORS debe autorizar el origen Flutter 127.0.0.1:8081")
    desconocidas = set(k for k, v in valores.items() if k.startswith("DATABASE_URL") and v)
    desconocidas -= set(CONEXIONES) | {"DATABASE_URL"}
    if desconocidas:
        raise ErrorConfiguracion("Hay variables DATABASE_URL adicionales; revisar su alcance")
    resultado = {k: v for k, v in valores.items()
                 if k.startswith("CAFETERIAS_") and v is not None
                 and k != "CAFETERIAS_UPLOAD_DIR"}
    resultado.update(CATALOGO_DATA_SOURCE="postgres_distribuido", PGSSLMODE="verify-full",
                     PGSSLROOTCERT=CA_DOCKER, PGGSSENCMODE="disable", PGCONNECT_TIMEOUT="5",
                     CAFETERIAS_UPLOAD_DIR="/app/uploads/productos")
    for variable, (nodo, rol) in CONEXIONES.items():
        if not valores.get(variable):
            raise ErrorConfiguracion(f"Falta {variable}")
        resultado[variable] = transformar_dsn(variable, valores[variable], nodo, rol, ca, raiz)
    alias = valores.get("DATABASE_URL")
    resultado["DATABASE_URL"] = (transformar_dsn("DATABASE_URL", alias, 0, "cafeterias_api", ca, raiz)
                                if alias else resultado["DATABASE_URL_N0"])
    return resultado, ca, imagenes


def serializar(valores: dict[str, str]) -> str:
    """Formato env_file raw de Compose, sin expansion de variables."""
    for k, v in valores.items():
        if not k.isascii() or not k.replace("_", "").isalnum() or any(c in v for c in "\r\n\0"):
            raise ErrorConfiguracion("Variable incompatible con formato raw")
        if v != v.strip():
            raise ErrorConfiguracion("Valor con espacios exteriores; revisar formato raw")
    return "# INT-07: archivo privado, no versionar.\n" + "".join(
        f"{k}={v}\n" for k, v in valores.items())


def guardar(destino: Path, valores: dict[str, str]) -> None:
    """Crear exclusivamente, sin sobrescribir configuracion existente."""
    texto = serializar(valores)
    try:
        fd = os.open(destino, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    except FileExistsError:
        raise ErrorConfiguracion("La configuracion Docker ya existe; no se sobrescribio") from None
    try:
        with os.fdopen(fd, "w", encoding="utf-8", newline="\n") as archivo:
            archivo.write(texto)
    except OSError:
        # El archivo fue creado exclusivamente por esta llamada.
        destino.unlink(missing_ok=True)
        raise


def autoprueba() -> int:
    """Solo datos ficticios y archivos temporales; no necesita Docker."""
    with tempfile.TemporaryDirectory(prefix="int07-prueba-") as temporal:
        raiz = Path(temporal)
        ca = raiz / "ca.crt"
        ca.write_text("-----BEGIN CERTIFICATE-----\nFICTICIO\n-----END CERTIFICATE-----\n")
        (raiz / "backend/uploads/productos").mkdir(parents=True)
        origen = raiz / ".env.int04"
        destino = raiz / ".env.int07.docker"
        datos = {"CATALOGO_DATA_SOURCE": "postgres_distribuido", "PGSSLMODE": "verify-full",
                 "PGSSLROOTCERT": str(ca), "CAFETERIAS_JWT_SECRET": "ficticio$#2026",
                 "CAFETERIAS_CORS_ORIGINS": "http://127.0.0.1:8081"}
        for variable, (nodo, rol) in CONEXIONES.items():
            datos[variable] = f"postgresql://{rol}:ficticio%40%24%23@localhost:{5433+nodo}/cafeterias_int_n{nodo}"
        origen.write_text("\n".join(f"{k}={v}" for k, v in datos.items()), encoding="utf-8")
        original = origen.read_bytes()
        salida, _, _ = preparar(origen, raiz)
        assert len(CONEXIONES) == 20
        for variable, (nodo, rol) in CONEXIONES.items():
            uri = urlsplit(salida[variable])
            assert uri.hostname == f"cafeterias-dat11-n{nodo}" and uri.port == 5432
            assert unquote(uri.password) == "ficticio@$#" and uri.username == rol
            assert uri.path == f"/cafeterias_int_n{nodo}"
            assert dict(parse_qsl(uri.query))["sslmode"] == "verify-full"
        assert salida["DATABASE_URL"] == salida["DATABASE_URL_N0"]
        print("OK: 20 conexiones, alias, roles, bases y caracteres reservados")
        guardar(destino, salida)
        contenido = destino.read_bytes()
        assert b"CAFETERIAS_JWT_SECRET=ficticio$#2026" in contenido
        try:
            guardar(destino, salida)
        except ErrorConfiguracion:
            assert destino.read_bytes() == contenido
        else:
            raise AssertionError("Se permitio sobrescribir")
        assert origen.read_bytes() == original
        print("OK: archivo raw, original intacto y rechazo de sobrescritura")
        for alteracion in (datos["DATABASE_URL_N0"].replace("5433", "5434"),
                           datos["DATABASE_URL_N0"] + "?sslmode=disable",
                           datos["DATABASE_URL_N0"] + "?hostaddr=127.0.0.1"):
            try:
                transformar_dsn("DATABASE_URL_N0", alteracion, 0, "cafeterias_api", ca, raiz)
            except ErrorConfiguracion:
                pass
            else:
                raise AssertionError("Se acepto una URI incompatible")
        print("OK: rechazo de puerto incorrecto, TLS debil y hostaddr")
    print("AUTOPRUEBA INT-07 APROBADA (sin conexiones reales)")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    modo = parser.add_mutually_exclusive_group()
    modo.add_argument("--autoprueba", action="store_true")
    modo.add_argument("--comprobar", action="store_true", help="Validar sin escribir el env")
    parser.add_argument("--env-file", type=Path, default=RAIZ / "backend/.env.int04")
    parser.add_argument("--rutas-json", action="store_true", help="Validar y devolver solo rutas")
    parser.add_argument("--asegurar", action="store_true", help="Crear si falta; nunca sobrescribir")
    args = parser.parse_args()
    if args.asegurar and (not args.rutas_json or args.comprobar or args.autoprueba):
        parser.error("--asegurar requiere --rutas-json")
    if args.rutas_json and (args.comprobar or args.autoprueba):
        parser.error("--rutas-json es un modo de comprobacion independiente")
    try:
        if args.autoprueba:
            return autoprueba()
        salida, ca, imagenes = preparar(args.env_file.resolve(), RAIZ)
        destino = RAIZ / "backend/.env.int07.docker"
        if args.rutas_json or args.comprobar:
            # Rechazar diferencias sin imprimir valores ni renovar credenciales.
            esperado = serializar(salida)
            if destino.exists() and destino.read_text(encoding="utf-8") != esperado:
                raise ErrorConfiguracion("Configuracion Docker diferente de INT-04; no se sobrescribio")
            if args.asegurar and not destino.exists():
                guardar(destino, salida)
            if args.rutas_json:
                print(json.dumps({"ca": str(ca), "imagenes": str(imagenes)}, ensure_ascii=True))
                return 0
        else:
            guardar(destino, salida)
        print("OK: 20 conexiones tecnicas y alias central preparados")
        print("CA publica (INT07_CA_FILE):", ca)
        print("Imagenes (INT07_UPLOAD_DIR):", imagenes)
        print("Solo comprobacion; sin escritura" if args.comprobar else "Archivo privado generado")
        return 0
    except ErrorConfiguracion as error:
        print(f"ERROR: {error}", file=sys.stderr)
        return 1
    except (OSError, ValueError, AssertionError):
        print("ERROR: no se pudo validar o preparar la configuracion", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
