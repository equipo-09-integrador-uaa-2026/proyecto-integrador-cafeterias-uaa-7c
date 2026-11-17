
import csv
import random
from collections import Counter
from datetime import UTC, datetime, timedelta
from pathlib import Path

COLUMNAS_EVENTO = [
    "id_evento",
    "fecha_hora_utc",
    "id_campus",
    "id_establecimiento",
    "id_producto",
    "tipo_evento",
    "duracion_ms",
    "resultado",
]

PRODUCTOS_POR_CAMPUS = {
    1: ((10, 1), (10, 2)),
    2: ((20, 1),),
}

TIPOS_EVENTO = (
    "consulta_menu",
    "consulta_producto",
    "consulta_disponibilidad",
)


def generar_eventos_csv(
    ruta: Path,
    cantidad: int,
    semilla: int,
) -> None:
    if type(cantidad) is not int or cantidad <= 0:
        raise ValueError("La cantidad debe ser un entero positivo")

    if type(semilla) is not int:
        raise ValueError("La semilla debe ser un entero")

    aleatorio = random.Random(semilla)
    inicio = datetime(2026, 11, 1, tzinfo=UTC)

    ruta.parent.mkdir(parents=True, exist_ok=True)

    with ruta.open("w", encoding="utf-8", newline="") as archivo:
        escritor = csv.DictWriter(
            archivo,
            fieldnames=COLUMNAS_EVENTO,
        )
        escritor.writeheader()

        for indice in range(cantidad):
            id_campus = 1 + indice % 2

            id_establecimiento, id_producto = aleatorio.choice(
                PRODUCTOS_POR_CAMPUS[id_campus]
            )

            fecha = inicio + timedelta(seconds=indice)

            escritor.writerow(
                {
                    "id_evento": indice + 1,
                    "fecha_hora_utc": fecha.isoformat(
                        timespec="seconds"
                    ).replace("+00:00", "Z"),
                    "id_campus": id_campus,
                    "id_establecimiento": id_establecimiento,
                    "id_producto": id_producto,
                    "tipo_evento": aleatorio.choice(TIPOS_EVENTO),
                    "duracion_ms": aleatorio.randint(20, 3000),
                    "resultado": (
                        "ok" if aleatorio.random() < 0.9 else "error"
                    ),
                }
            )


def resumir_eventos_csv(
    ruta: Path,
) -> tuple[int, dict[int, int]]:
    conteos: Counter[int] = Counter()
    total = 0

    with ruta.open("r", encoding="utf-8", newline="") as archivo:
        lector = csv.DictReader(archivo)

        if lector.fieldnames != COLUMNAS_EVENTO:
            raise ValueError("Encabezados de eventos invalidos")

        for fila in lector:
            if None in fila or any(
                valor is None for valor in fila.values()
            ):
                raise ValueError("Fila de eventos incompleta")

            try:
                campus = int(fila["id_campus"])
            except (TypeError, ValueError) as error:
                raise ValueError(
                    "Identificador de campus invalido"
                ) from error

            if campus not in PRODUCTOS_POR_CAMPUS:
                raise ValueError(
                    "Campus no definido en datos demo"
                )

            conteos[campus] += 1
            total += 1

    return total, dict(sorted(conteos.items()))
