"""Tres graficas con datos del catalogo PostgreSQL usado por FastAPI.

No genera ventas ni eventos sinteticos y no modifica la base de datos.
"""

import argparse
import os
from collections.abc import Sequence
from pathlib import Path

import pandas as pd
from matplotlib.figure import Figure

from cafeterias_api.domain.models import Alimento, Campus, Establecimiento
from cafeterias_api.repositories.postgresql import (
    RepositorioAlimentosPostgres,
    RepositorioOrganizacionPostgres,
)


def analizar_catalogo(
    campus: Sequence[Campus],
    establecimientos: Sequence[Establecimiento],
    alimentos: Sequence[Alimento],
) -> pd.DataFrame:
    """Cruzar los registros reales por campus usando pandas."""
    if not campus:
        raise ValueError("PostgreSQL no devolvio campus; no se inventaran datos")

    resumen = pd.DataFrame(
        [{"id_campus": item.id_campus, "campus": item.nombre} for item in campus]
    ).set_index("id_campus")

    tabla_establecimientos = pd.DataFrame(
        [{"id_campus": item.id_campus} for item in establecimientos],
        columns=["id_campus"],
    )
    conteos = tabla_establecimientos.groupby("id_campus").size()

    tabla_productos = pd.DataFrame(
        [
            {
                "id_campus": item.id_campus,
                "disponible": item.disponible,
                "precio": float(item.precio),
            }
            for item in alimentos
        ],
        columns=["id_campus", "disponible", "precio"],
    )
    disponibles = tabla_productos.loc[tabla_productos["disponible"]]
    no_disponibles = tabla_productos.loc[~tabla_productos["disponible"]]
    conteos_disponibles = disponibles.groupby("id_campus").size()
    conteos_no_disponibles = no_disponibles.groupby("id_campus").size()
    medias = disponibles.groupby("id_campus")["precio"].mean()

    resumen["establecimientos_activos"] = [
        int(conteos.get(identificador, 0)) for identificador in resumen.index
    ]
    resumen["productos_disponibles"] = [
        int(conteos_disponibles.get(identificador, 0))
        for identificador in resumen.index
    ]
    resumen["productos_no_disponibles"] = [
        int(conteos_no_disponibles.get(identificador, 0))
        for identificador in resumen.index
    ]
    resumen["precio_medio_disponibles_mxn"] = [
        float(medias.get(identificador, float("nan")))
        for identificador in resumen.index
    ]
    return resumen.reset_index()


def generar_graficas_catalogo(resumen: pd.DataFrame, destino: Path) -> list[Path]:
    """Generar PNG y resumen CSV, sin rellenar datos faltantes con valores falsos."""
    if resumen.empty:
        raise ValueError("Se requieren campus reales para generar las graficas")

    destino.mkdir(parents=True, exist_ok=True)
    resumen.to_csv(destino / "resumen_catalogo.csv", index=False, encoding="utf-8")

    etiquetas = resumen["campus"].tolist()
    rutas: list[Path] = []

    # 1. Establecimientos activos por campus.
    figura = Figure(figsize=(10, 5))
    eje = figura.subplots()
    eje.bar(etiquetas, resumen["establecimientos_activos"])
    eje.set_title("Establecimientos activos por campus")
    eje.set_ylabel("Cantidad de establecimientos")
    eje.tick_params(axis="x", labelrotation=12)
    eje.grid(axis="y", alpha=0.25)
    figura.tight_layout()
    rutas.append(destino / "establecimientos_por_campus.png")
    figura.savefig(rutas[-1], dpi=160)

    # 2. Disponibilidad del menu por campus.
    figura = Figure(figsize=(10, 5))
    eje = figura.subplots()
    eje.bar(etiquetas, resumen["productos_disponibles"], label="Disponibles")
    eje.bar(
        etiquetas,
        resumen["productos_no_disponibles"],
        bottom=resumen["productos_disponibles"],
        label="No disponibles",
    )
    eje.set_title("Disponibilidad de productos del menu por campus")
    eje.set_ylabel("Productos ofertados en el menu")
    eje.tick_params(axis="x", labelrotation=12)
    eje.legend()
    eje.grid(axis="y", alpha=0.25)
    figura.tight_layout()
    rutas.append(destino / "disponibilidad_menu_por_campus.png")
    figura.savefig(rutas[-1], dpi=160)

    # 3. Precio promedio actual de los productos disponibles.
    figura = Figure(figsize=(10, 5))
    eje = figura.subplots()
    con_precio = resumen.dropna(subset=["precio_medio_disponibles_mxn"])
    if con_precio.empty:
        eje.text(
            0.5,
            0.5,
            "Sin precios disponibles en el catalogo actual",
            ha="center",
            va="center",
            transform=eje.transAxes,
        )
    else:
        eje.bar(
            con_precio["campus"],
            con_precio["precio_medio_disponibles_mxn"],
        )
    eje.set_title("Precio promedio de productos disponibles por campus")
    eje.set_ylabel("Precio promedio (MXN)")
    eje.tick_params(axis="x", labelrotation=12)
    eje.grid(axis="y", alpha=0.25)
    figura.tight_layout()
    rutas.append(destino / "precio_promedio_por_campus.png")
    figura.savefig(rutas[-1], dpi=160)

    return rutas


def main() -> None:
    """Extraer el catalogo PostgreSQL configurado para FastAPI y generar graficas."""
    parser = argparse.ArgumentParser(description="Graficas con datos del sistema")
    parser.add_argument(
        "--salida",
        type=Path,
        default=Path("generated/graficas_catalogo_real"),
    )
    argumentos = parser.parse_args()
    dsn = os.getenv("DATABASE_URL")
    if not dsn:
        raise RuntimeError("DATABASE_URL no esta configurada")

    organizacion = RepositorioOrganizacionPostgres(dsn)
    campus = organizacion.listar_campus()
    establecimientos = organizacion.listar_establecimientos()
    alimentos = RepositorioAlimentosPostgres(dsn).listar()

    resumen = analizar_catalogo(campus, establecimientos, alimentos)
    archivos = generar_graficas_catalogo(resumen, argumentos.salida)

    print("FUENTE: catalogo PostgreSQL consultado por FastAPI (solo lectura)")
    print(f"CAMPUS: {len(campus)}")
    print(f"ESTABLECIMIENTOS ACTIVOS: {len(establecimientos)}")
    print(f"PRODUCTOS EN MENUS ACTIVOS: {len(alimentos)}")
    for ruta in archivos:
        print(f"GRAFICA: {ruta.name}")
    print("ANALISIS DE DATOS DEL SISTEMA COMPLETADO")


if __name__ == "__main__":
    main()
