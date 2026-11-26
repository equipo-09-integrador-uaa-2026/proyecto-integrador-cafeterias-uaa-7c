
"""Graficas reproducibles basadas en agregaciones de MongoDB."""

from pathlib import Path

from matplotlib.figure import Figure


def generar_graficas(
    eventos_tipo: list[dict],
    resultados_campus: list[dict],
    duraciones_tipo: list[dict],
    carpeta: Path,
) -> list[Path]:
    """Generar tres graficas PNG con datos agregados reales."""

    if not eventos_tipo or not resultados_campus or not duraciones_tipo:
        raise ValueError(
            "No hay suficientes datos para generar las graficas"
        )

    carpeta.mkdir(parents=True, exist_ok=True)
    archivos = []

    # Grafica 1: cantidad de consultas por tipo.
    tipos = [fila["_id"] for fila in eventos_tipo]
    cantidades = [fila["total"] for fila in eventos_tipo]

    figura = Figure(figsize=(9, 5))
    eje = figura.subplots()

    eje.bar(tipos, cantidades)
    eje.set_title("Consultas por tipo de evento")
    eje.set_xlabel("Tipo de consulta")
    eje.set_ylabel("Cantidad de eventos")
    eje.tick_params(axis="x", labelrotation=15)
    eje.grid(axis="y", alpha=0.25)

    figura.tight_layout()

    ruta = carpeta / "consultas_por_tipo.png"
    figura.savefig(ruta, dpi=160)
    archivos.append(ruta)

    # Grafica 2: porcentaje de exito y error por campus.
    campus = [
        f"Campus {fila['_id']}"
        for fila in resultados_campus
    ]

    porcentajes_ok = [
        100 * fila["exitos"] / fila["total"]
        for fila in resultados_campus
    ]

    porcentajes_error = [
        100 - porcentaje
        for porcentaje in porcentajes_ok
    ]

    figura = Figure(figsize=(9, 5))
    eje = figura.subplots()

    eje.bar(
        campus,
        porcentajes_ok,
        label="Exitosas",
    )

    eje.bar(
        campus,
        porcentajes_error,
        bottom=porcentajes_ok,
        label="Fallidas",
    )

    eje.set_title("Resultados de consultas por campus")
    eje.set_xlabel("Campus sintetico")
    eje.set_ylabel("Porcentaje de eventos")
    eje.set_ylim(0, 100)
    eje.legend()

    figura.tight_layout()

    ruta = carpeta / "resultados_por_campus.png"
    figura.savefig(ruta, dpi=160)
    archivos.append(ruta)

    # Grafica 3: duracion promedio por tipo.
    tipos = [fila["_id"] for fila in duraciones_tipo]

    promedios = [
        fila["promedio_ms"]
        for fila in duraciones_tipo
    ]

    figura = Figure(figsize=(9, 5))
    eje = figura.subplots()

    eje.bar(tipos, promedios)
    eje.set_title("Duracion promedio por tipo de consulta")
    eje.set_xlabel("Tipo de consulta")
    eje.set_ylabel("Duracion promedio (ms)")
    eje.tick_params(axis="x", labelrotation=15)
    eje.grid(axis="y", alpha=0.25)

    figura.tight_layout()

    ruta = carpeta / "duracion_promedio_por_tipo.png"
    figura.savefig(ruta, dpi=160)
    archivos.append(ruta)

    return archivos
