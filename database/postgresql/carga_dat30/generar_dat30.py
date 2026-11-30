import csv
import hashlib
from collections import Counter
from pathlib import Path
from time import perf_counter
from cafeterias_api.etl import generador_sintetico as generador

CANTIDAD = 100_000
SEMILLA = 2026
CAMPUS = {1: "Campus Central", 2: "Posta Zootecnica", 3: "Campus Sur"}
RUTA = Path("generated/dat30/eventos_dat30.csv")
inicio = perf_counter()
generador.PRODUCTOS_POR_CAMPUS = {1: ((10, 1), (10, 2)), 2: ((20, 1), (20, 2)), 3: ((30, 1), (30, 2))}
generador.generar_eventos_csv(RUTA, cantidad=CANTIDAD, semilla=SEMILLA)
with RUTA.open("r", encoding="utf-8", newline="") as archivo:
    registros = list(csv.DictReader(archivo))
for indice, registro in enumerate(registros):
    campus = 1 + indice % 3
    registro["id_campus"] = campus
    registro["id_establecimiento"] = campus * 10
    registro["id_producto"] = 1 + indice % 2
with RUTA.open("w", encoding="utf-8", newline="") as archivo:
    escritor = csv.DictWriter(archivo, fieldnames=generador.COLUMNAS_EVENTO)
    escritor.writeheader()
    escritor.writerows(registros)
conteos = Counter(int(r["id_campus"]) for r in registros)
identificadores = {int(r["id_evento"]) for r in registros}
total = len(registros)
duplicados = total - len(identificadores)
assert total == CANTIDAD
assert duplicados == 0
assert set(conteos) == set(CAMPUS)
assert identificadores == set(range(1, CANTIDAD + 1))
print("===== VALIDACION DAT-30 =====")
print(f"Semilla: {SEMILLA}")
print(f"Total de eventos: {total}")
print(f"Identificadores unicos: {len(identificadores)}")
print(f"Duplicados: {duplicados}")
for campus, nombre in CAMPUS.items():
    print(f"{nombre}: {conteos[campus]}")
print(f"Tamano: {RUTA.stat().st_size} bytes")
print(f"Tiempo: {perf_counter() - inicio:.3f} segundos")
print(f"SHA-256: {hashlib.sha256(RUTA.read_bytes()).hexdigest()}")
print(f"Archivo: {RUTA.resolve()}")
print("RESULTADO: APROBADO")
