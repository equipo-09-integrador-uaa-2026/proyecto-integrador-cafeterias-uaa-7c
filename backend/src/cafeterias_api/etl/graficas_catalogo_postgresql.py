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

    resumen["establecimientos_activos"] = conteos.reindex(
        resumen.index, fill_value=0
    ).astype(int)
    resumen["productos_disponibles"] = conteos_disponibles.reindex(
        resumen.index, fill_value=0
    ).astype(int)
    resumen["productos_no_disponibles"] = conteos_no_disponibles.reindex(
        resumen.index, fill_value=0
    ).astype(int)
    resumen["precio_medio_disponibles_mxn"] = medias.reindex(resumen.index)
    return resumen.reset_index()


def generar_graficas_catalogo(resumen: pd.DataFrame, destino: Path) -> list[Path]:
    """Tres PNG con los colores de TemaApp; solo cambia su presentacion visual."""
    from matplotlib.patches import FancyBboxPatch, Patch
    from matplotlib.ticker import FuncFormatter, MaxNLocator

    if resumen.empty:
        raise ValueError("Se requieren campus reales para generar las graficas")

    destino.mkdir(parents=True, exist_ok=True)
    resumen.to_csv(destino / "resumen_catalogo.csv", index=False, encoding="utf-8")

    # Paleta compartida con app_flutter/lib/tema/tema_app.dart.
    cafe_oscuro = "#3E2C23"
    cafe_medio = "#6B5246"
    cafe = "#8D6E63"
    naranja = "#F2A65A"
    borde = "#EADFD3"

    etiquetas = [str(nombre) for nombre in resumen["campus"].tolist()]
    posiciones = list(range(len(etiquetas)))
    rutas: list[Path] = []

    def preparar_eje(eje, *, grid: str) -> None:
        """Ejes limpios, texto cafe y lineas crema discretas."""
        eje.set_facecolor("white")
        for borde_eje in eje.spines.values():
            borde_eje.set_visible(False)
        eje.tick_params(axis="both", which="both", length=0, labelsize=11, colors=cafe_medio)
        eje.set_axisbelow(True)
        eje.grid(axis=grid, color=borde, linewidth=0.9, alpha=0.75)

    def barra_redondeada(eje, x, altura, color, *, ancho=0.55) -> None:
        if altura <= 0:
            return
        eje.add_patch(
            FancyBboxPatch(
                (x - ancho / 2, 0),
                ancho,
                altura,
                boxstyle="round,pad=0,rounding_size=0.08",
                linewidth=0,
                facecolor=color,
                zorder=3,
            )
        )

    def guardar(figura: Figure, nombre: str) -> None:
        figura.patch.set_facecolor("white")
        figura.tight_layout(pad=1.7)
        ruta = destino / nombre
        figura.savefig(ruta, dpi=160, facecolor="white")
        rutas.append(ruta)

    # 1. Establecimientos por campus: barras cafe oscuro con valor visible.
    cantidades = [int(valor) for valor in resumen["establecimientos_activos"]]
    figura = Figure(figsize=(9, 4.3))
    eje = figura.subplots()
    preparar_eje(eje, grid="y")
    maximo = max(cantidades, default=0)
    limite = max(1.5, maximo * 1.35)
    eje.set_xlim(-0.6, len(etiquetas) - 0.4)
    eje.set_ylim(0, limite)
    eje.set_xticks(posiciones, etiquetas)
    eje.yaxis.set_major_locator(MaxNLocator(integer=True, nbins=5))
    eje.set_ylabel("Establecimientos activos", color=cafe_medio, labelpad=10)
    for posicion, cantidad in zip(posiciones, cantidades, strict=True):
        barra_redondeada(eje, posicion, cantidad, cafe_oscuro)
        eje.text(
            posicion,
            cantidad + limite * 0.035,
            str(cantidad),
            ha="center",
            va="bottom",
            color=cafe_oscuro,
            fontsize=12,
            fontweight="bold",
        )
    guardar(figura, "establecimientos_por_campus.png")

    # 2. Disponibilidad: barras horizontales apiladas y legenda calida.
    disponibles = [int(valor) for valor in resumen["productos_disponibles"]]
    no_disponibles = [int(valor) for valor in resumen["productos_no_disponibles"]]
    totales = [a + b for a, b in zip(disponibles, no_disponibles, strict=True)]
    figura = Figure(figsize=(9, max(3.7, len(etiquetas) * 0.9 + 1.2)))
    eje = figura.subplots()
    preparar_eje(eje, grid="x")
    eje.barh(posiciones, disponibles, color=cafe, height=0.48, linewidth=0, zorder=3)
    eje.barh(
        posiciones,
        no_disponibles,
        left=disponibles,
        color=naranja,
        height=0.48,
        linewidth=0,
        zorder=3,
    )
    eje.set_yticks(posiciones, etiquetas)
    eje.set_ylim(-0.65, len(etiquetas) - 0.35)
    eje.invert_yaxis()
    maximo = max(totales, default=0)
    eje.set_xlim(0, max(1.5, maximo * 1.23))
    eje.xaxis.set_major_locator(MaxNLocator(integer=True, nbins=5))
    eje.set_xlabel("Productos en menu", color=cafe_medio, labelpad=10)
    eje.legend(
        handles=[
            Patch(facecolor=cafe, label="Disponibles"),
            Patch(facecolor=naranja, label="No disponibles"),
        ],
        loc="upper right",
        bbox_to_anchor=(1.0, 1.17),
        frameon=False,
        ncol=2,
        labelcolor=cafe_medio,
        fontsize=10,
    )
    for posicion, cantidad in zip(posiciones, totales, strict=True):
        eje.text(
            cantidad + max(0.04, maximo * 0.035),
            posicion,
            str(cantidad),
            ha="left",
            va="center",
            color=cafe_oscuro,
            fontsize=11,
            fontweight="bold",
        )
    guardar(figura, "disponibilidad_menu_por_campus.png")

    # 3. Precios: barras horizontales cafe; los campus sin datos NO son cero pesos.
    promedios = resumen["precio_medio_disponibles_mxn"].tolist()
    valores = [float(precio) for precio in promedios if pd.notna(precio)]
    maximo = max(valores, default=0.0)
    figura = Figure(figsize=(9, max(3.7, len(etiquetas) * 0.9 + 1.2)))
    eje = figura.subplots()
    preparar_eje(eje, grid="x")
    eje.set_yticks(posiciones, etiquetas)
    eje.set_ylim(-0.65, len(etiquetas) - 0.35)
    eje.invert_yaxis()
    eje.set_xlabel("Precio promedio (MXN)", color=cafe_medio, labelpad=10)
    if valores:
        eje.set_xlim(0, maximo * 1.42 if maximo > 0 else 1)
        eje.xaxis.set_major_formatter(FuncFormatter(lambda valor, _: f"${valor:,.0f}"))
        for posicion, precio in zip(posiciones, promedios, strict=True):
            if pd.notna(precio):
                cantidad = float(precio)
                eje.add_patch(
                    FancyBboxPatch(
                        (0, posicion - 0.24),
                        cantidad,
                        0.48,
                        boxstyle="round,pad=0,rounding_size=0.11",
                        linewidth=0,
                        facecolor=cafe,
                        zorder=3,
                    )
                )
                eje.text(
                    cantidad + max(0.2, maximo * 0.025),
                    posicion,
                    f"${cantidad:,.2f}",
                    ha="left",
                    va="center",
                    color=cafe_oscuro,
                    fontsize=11,
                    fontweight="bold",
                )
            else:
                eje.text(
                    maximo * 0.02,
                    posicion,
                    "Sin productos disponibles",
                    ha="left",
                    va="center",
                    color=cafe_medio,
                    fontsize=10,
                    style="italic",
                )
    else:
        eje.set_xticks([])
        eje.text(
            0.5,
            0.5,
            "Sin precios disponibles en el catalogo actual",
            transform=eje.transAxes,
            ha="center",
            va="center",
            color=cafe_medio,
            fontsize=12,
        )
    guardar(figura, "precio_promedio_por_campus.png")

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
