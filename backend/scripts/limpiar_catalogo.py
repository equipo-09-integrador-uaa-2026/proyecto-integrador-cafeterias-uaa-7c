
from pathlib import Path

import pandas as pd

from cafeterias_api.etl.limpieza import COLUMNAS, limpiar_catalogo


def main() -> None:
    backend = Path(__file__).resolve().parents[1]

    origen = backend / "examples" / "catalogo_sucio.csv"
    destino = backend / "generated" / "catalogo_limpio.csv"

    with origen.open(
        "r", encoding="utf-8-sig", newline=""
    ) as archivo:
        entrada = pd.read_csv(
            archivo,
            dtype=str,
            keep_default_na=False,
        )

    limpio, resumen = limpiar_catalogo(entrada)

    destino.parent.mkdir(parents=True, exist_ok=True)

    with destino.open(
        "w", encoding="utf-8", newline=""
    ) as archivo:
        limpio.to_csv(
            archivo,
            index=False,
            columns=COLUMNAS,
        )

    print(f"Filas de entrada: {resumen['entrada']}")
    print(f"Filas validas: {resumen['validos']}")
    print(f"Filas descartadas: {resumen['descartados']}")

    for motivo in (
        "faltante",
        "id_invalido",
        "precio_invalido",
        "disponibilidad_invalida",
        "duplicado",
    ):
        print(f"  {motivo}: {resumen[motivo]}")

    print(f"CSV limpio: {destino}")


if __name__ == "__main__":
    main()
