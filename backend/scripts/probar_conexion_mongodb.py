
"""Verificacion local de MongoDB con credenciales no versionadas."""

from pathlib import Path
from urllib.parse import quote

from cafeterias_api.repositories.mongodb import RepositorioEventosMongo


def cargar_variables_locales(ruta: Path) -> dict[str, str]:
    """Leer el archivo .env privado del laboratorio MongoDB."""

    if not ruta.is_file():
        raise RuntimeError(
            "No existe mongodb/.env. Configure primero el laboratorio."
        )

    variables = {}

    for linea in ruta.read_text(encoding="utf-8").splitlines():
        if not linea.strip() or linea.lstrip().startswith("#"):
            continue

        clave, separador, valor = linea.partition("=")

        if separador:
            variables[clave.strip()] = valor.strip()

    return variables


def aplicar_tls_local(uri: str) -> str:
    """Use INT08 local CA when present; legacy isolated labs remain usable."""
    from urllib.parse import urlencode

    ca = Path(__file__).resolve().parents[1] / "generated/int08/mongodb/ca.crt"
    if ca.is_file():
        return uri + "&" + urlencode({"tls": "true", "tlsCAFile": str(ca)})
    return uri


def main() -> None:
    ruta_env = (
        Path(__file__).resolve().parents[1]
        / "mongodb"
        / ".env"
    )

    variables = cargar_variables_locales(ruta_env)

    usuario = variables["MONGO_APP_USER"]
    contrasena = variables["MONGO_APP_PASSWORD"]

    usuario_url = quote(usuario, safe="")
    contrasena_url = quote(contrasena, safe="")

    uri = (
        f"mongodb://{usuario_url}:{contrasena_url}"
        "@127.0.0.1:27018/cafeterias_uaa_analitica"
        "?authSource=cafeterias_uaa_analitica"
    )

    repositorio = RepositorioEventosMongo(aplicar_tls_local(uri))

    try:
        repositorio.verificar_conexion()
        print("OK: conexion real con MongoDB")

        repositorio.crear_indices()
        print("OK: indice unico de eventos creado")
        print("OK: indice de campus y tipo creado")

        print("INTEGRACION PYTHON-MONGODB INICIAL APROBADA")
    finally:
        repositorio.cerrar()


if __name__ == "__main__":
    main()
