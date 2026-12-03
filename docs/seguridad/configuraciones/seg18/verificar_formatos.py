import csv
import json
import sys

from pathlib import Path


BASE = Path(__file__).resolve().parent / "registros"
fallidas = 0

for nombre, esperado in [
    ("preliminar", 2),
    ("definitivo", 13),
]:
    ruta = BASE / nombre

    eventos_json = json.loads(
        (ruta / "eventos.json").read_text(encoding="utf-8")
    )

    with (ruta / "eventos.csv").open(
        encoding="utf-8", newline=""
    ) as archivo:
        eventos_csv = list(csv.DictReader(archivo))

    normalizados = [
        {
            clave: "" if valor is None else str(valor)
            for clave, valor in evento.items()
        }
        for evento in eventos_json
    ]

    valido = (
        len(eventos_json) == esperado
        and len(eventos_csv) == esperado
        and normalizados == eventos_csv
    )

    print(f"===== {nombre.upper()} =====")
    print(f"JSON: {len(eventos_json)}")
    print(f"CSV: {len(eventos_csv)}")
    print(f"Campos por evento: {len(eventos_json[0]) if eventos_json else 0}")
    print(f"Contenido equivalente: {valido}")
    print(f"Resultado: {'PASS' if valido else 'FAIL'}")

    if not valido:
        fallidas += 1

print("===== RESULTADO FINAL =====")
print(f"Formatos aprobados: {2 - fallidas}/2")

sys.exit(0 if fallidas == 0 else 1)
