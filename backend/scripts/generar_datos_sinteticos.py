
import argparse
from pathlib import Path
from time import perf_counter

from cafeterias_api.etl.generador_sintetico import (
    generar_eventos_csv,
    resumir_eventos_csv,
)


def main() -> None:
    parser = argparse.ArgumentParser(
        description=(
            "Genera eventos sintéticos del catálogo "
            "de Cafeterías UAA."
        )
    )

    parser.add_argument(
        "--cantidad",
        type=int,
        default=100_000,
    )

    parser.add_argument(
        "--semilla",
        type=int,
        default=2026,
    )

    parser.add_argument(
        "--salida",
        type=Path,
        default=Path("generated/eventos_sinteticos.csv"),
    )

    argumentos = parser.parse_args()

    inicio = perf_counter()

    generar_eventos_csv(
        argumentos.salida,
        argumentos.cantidad,
        argumentos.semilla,
    )

    total, por_campus = resumir_eventos_csv(
        argumentos.salida
    )

    segundos = perf_counter() - inicio

    if total != argumentos.cantidad:
        raise RuntimeError(
            "La cantidad de registros no coincide con la solicitada"
        )

    print(f"Semilla: {argumentos.semilla}")
    print(f"Eventos generados y verificados: {total}")

    for campus, cantidad in por_campus.items():
        print(f"Campus demo {campus}: {cantidad}")

    print(
        f"Tiempo de generacion y verificacion: "
        f"{segundos:.3f} s"
    )

    print(
        f"Tamano del archivo: "
        f"{argumentos.salida.stat().st_size:,} bytes"
    )

    print(f"Archivo: {argumentos.salida.resolve()}")
    print(
        "Todos los eventos son sintéticos; "
        "no son pedidos reales."
    )


if __name__ == "__main__":
    main()
