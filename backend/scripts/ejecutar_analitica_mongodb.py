
"""Generar, importar y analizar eventos sinteticos con MongoDB."""

import argparse
from pathlib import Path
from urllib.parse import quote

from probar_conexion_mongodb import aplicar_tls_local, cargar_variables_locales

from cafeterias_api.etl.analitica_mongodb import (
    importar_eventos_csv,
)
from cafeterias_api.etl.generador_sintetico import (
    generar_eventos_csv,
)
from cafeterias_api.etl.graficas_mongodb import (
    generar_graficas,
)
from cafeterias_api.repositories.mongodb import (
    RepositorioEventosMongo,
)


def obtener_uri_local() -> str:
    ruta = (
        Path(__file__).resolve().parents[1]
        / "mongodb"
        / ".env"
    )

    variables = cargar_variables_locales(ruta)

    usuario = quote(
        variables["MONGO_APP_USER"],
        safe="",
    )

    clave = quote(
        variables["MONGO_APP_PASSWORD"],
        safe="",
    )

    uri = (
        f"mongodb://{usuario}:{clave}"
        "@127.0.0.1:27018/cafeterias_uaa_analitica"
        "?authSource=cafeterias_uaa_analitica"
    )
    return aplicar_tls_local(uri)


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Analitica sintetica Python y MongoDB",
    )

    parser.add_argument(
        "--cantidad",
        type=int,
        default=1000,
    )

    parser.add_argument(
        "--semilla",
        type=int,
        default=2026,
    )

    argumentos = parser.parse_args()

    carpeta = (
        Path(__file__).resolve().parents[1]
        / "generated"
        / "analitica_mongodb"
    )

    carpeta.mkdir(parents=True, exist_ok=True)

    ruta_csv = carpeta / "eventos_consulta.csv"

    generar_eventos_csv(
        ruta_csv,
        cantidad=argumentos.cantidad,
        semilla=argumentos.semilla,
    )

    print(f"OK: CSV sintetico generado ({argumentos.cantidad} eventos)")

    repositorio = RepositorioEventosMongo(
        obtener_uri_local()
    )

    try:
        repositorio.verificar_conexion()
        repositorio.crear_indices()

        total, nuevos, existentes = importar_eventos_csv(
            repositorio,
            ruta_csv,
        )

        print(f"OK: eventos procesados: {total}")
        print(f"OK: eventos nuevos: {nuevos}")
        print(f"OK: eventos existentes: {existentes}")

        almacenados = repositorio.contar_eventos()

        print(f"OK: documentos MongoDB: {almacenados}")

        if almacenados != total:
            raise RuntimeError(
                "La coleccion contiene otros eventos. "
                "No se generaran graficas de un conjunto mezclado."
            )

        eventos_tipo = repositorio.eventos_por_tipo()
        resultados_campus = repositorio.resultados_por_campus()
        duraciones_tipo = (
            repositorio.duracion_promedio_por_tipo()
        )

        archivos = generar_graficas(
            eventos_tipo,
            resultados_campus,
            duraciones_tipo,
            carpeta,
        )

        for archivo in archivos:
            print(f"OK: grafica generada: {archivo.name}")

        print("ANALITICA MONGODB Y MATPLOTLIB APROBADA")

    finally:
        repositorio.cerrar()


if __name__ == "__main__":
    main()
