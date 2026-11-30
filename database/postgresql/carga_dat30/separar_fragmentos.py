import csv
from pathlib import Path
from collections import Counter
carpeta = Path("backend/generated/dat30")
with (carpeta / "eventos_dat30.csv").open("r", encoding="utf-8", newline="") as archivo:
    lector = csv.DictReader(archivo)
    columnas = lector.fieldnames
    registros = list(lector)
assert len(registros) == 100_000
assert len({r["id_evento"] for r in registros}) == 100_000
assert {r["id_campus"] for r in registros} == {"1", "2", "3"}
conteos = Counter()
for campus in range(1, 4):
    fragmento = [r for r in registros if int(r["id_campus"]) == campus]
    destino = carpeta / f"eventos_n{campus}.csv"
    with destino.open("w", encoding="utf-8", newline="") as archivo:
        escritor = csv.DictWriter(archivo, fieldnames=columnas)
        escritor.writeheader()
        escritor.writerows(fragmento)
    conteos[campus] = len(fragmento)
    print(f"N{campus}: {len(fragmento)} registros | {destino.stat().st_size} bytes")
assert sum(conteos.values()) == len(registros)
print(f"Total original: {len(registros)}")
print(f"Total fragmentado: {sum(conteos.values())}")
print("Registros faltantes: 0")
print("RESULTADO: APROBADO")
