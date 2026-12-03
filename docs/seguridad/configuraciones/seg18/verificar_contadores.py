import json
import sys

from collections import Counter
from pathlib import Path


BASE = Path(__file__).resolve().parent / "registros"


def cargar(ruta):
    return json.loads(ruta.read_text(encoding="utf-8"))


def contadores(ruta):
    resultado = {}

    for elemento in cargar(ruta)["nftables"]:
        regla = elemento.get("rule")

        if not regla:
            continue

        expresiones = regla["expr"]

        log = next(
            (e["log"] for e in expresiones if "log" in e),
            None
        )

        contador = next(
            (e["counter"] for e in expresiones if "counter" in e),
            None
        )

        if log is not None and contador is not None:
            prefijo = log["prefix"].strip()

            if prefijo in resultado:
                raise ValueError(f"Prefijo duplicado: {prefijo}")

            resultado[prefijo] = (
                contador["packets"],
                contador["bytes"]
            )

    return resultado


iniciales = contadores(BASE / "contadores_iniciales.json")
finales = contadores(BASE / "contadores_finales.json")
eventos = cargar(BASE / "definitivo/eventos.json")

paquetes = Counter(e["evento"] for e in eventos)
bytes_ip = Counter()

for evento in eventos:
    bytes_ip[evento["evento"]] += evento["bytes_ip"]

categorias = sorted(
    set(iniciales) | set(finales) | set(paquetes)
)

aprobadas = 0
fallidas = 0

print("===== CORRELACION NFLOG / NFTABLES =====")

for categoria in categorias:
    if categoria not in iniciales or categoria not in finales:
        print(f"{categoria} | FAIL | Contador faltante")
        fallidas += 1
        continue

    p_inicial, b_inicial = iniciales[categoria]
    p_final, b_final = finales[categoria]

    esperado_p = p_final - p_inicial
    esperado_b = b_final - b_inicial

    valido = (
        esperado_p == paquetes[categoria]
        and esperado_b == bytes_ip[categoria]
    )

    estado = "PASS" if valido else "FAIL"

    print(
        f"{categoria} | "
        f"Paquetes: {esperado_p}/{paquetes[categoria]} | "
        f"Bytes: {esperado_b}/{bytes_ip[categoria]} | "
        f"{estado}"
    )

    if valido:
        aprobadas += 1
    else:
        fallidas += 1

print("===== RESULTADOS =====")
print(f"Categorias aprobadas: {aprobadas}")
print(f"Categorias fallidas: {fallidas}")
print(f"Eventos totales: {len(eventos)}")

sys.exit(0 if aprobadas == 7 and fallidas == 0 else 1)
