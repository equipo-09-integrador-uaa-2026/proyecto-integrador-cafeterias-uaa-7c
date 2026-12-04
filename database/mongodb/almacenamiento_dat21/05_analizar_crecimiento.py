"""DAT-21: Analisis de almacenamiento MongoDB."""

import csv
from pathlib import Path

import matplotlib

matplotlib.use("Agg")

import matplotlib.pyplot as plt

RAIZ = Path(__file__).resolve().parents[3]
RESULTADOS = RAIZ / "docs/ingenieria/resultados/dat21"
ARCHIVO = RESULTADOS / "mediciones_mongodb.csv"

MIB = 1024**2

ETAPAS = [
    "M00", "M01", "M02", "M03",
    "M04", "M05", "M06"
]

ESPERADOS = [
    0, 10000, 25000, 50000,
    75000, 100000, 100000
]

CAMPOS = [
    "documentos",
    "datos_bytes",
    "almacenamiento_bytes",
    "indices_bytes",
    "total_bytes",
    "numero_indices",
]

with ARCHIVO.open(
    encoding="utf-8-sig", newline=""
) as archivo:
    datos = list(csv.DictReader(archivo))

assert len(datos) == 7
assert [f["medicion"] for f in datos] == ETAPAS

for fila, esperado in zip(datos, ESPERADOS):

    for campo in CAMPOS:
        fila[campo] = int(fila[campo])

    assert fila["documentos"] == esperado
    assert fila["numero_indices"] == 3
    assert fila["replica"].lower() == "false"

    assert (
        fila["almacenamiento_bytes"]
        + fila["indices_bytes"]
        == fila["total_bytes"]
    )

print("===== DAT-21: VALIDACION MONGODB =====")
print("Mediciones: 7/7")
print("Conteos: CORRECTOS")
print("Indices: 3/3")
print("Topologia: STANDALONE")
print("Consistencia de metricas: CORRECTA")

inicial = datos[0]
final = datos[-1]

crecimiento = (
    final["total_bytes"] - inicial["total_bytes"]
)

porcentaje = (
    crecimiento / inicial["total_bytes"] * 100
)

resumen = {
    "nodo": "MONGODB-STANDALONE",
    "documentos_finales": final["documentos"],
    "datos_logicos_bytes": final["datos_bytes"],
    "almacenamiento_inicial_bytes": inicial["total_bytes"],
    "almacenamiento_final_bytes": final["total_bytes"],
    "crecimiento_bytes": crecimiento,
    "crecimiento_mib": round(crecimiento / MIB, 4),
    "crecimiento_porcentaje": round(porcentaje, 2),
    "documentos_almacenamiento_bytes": final["almacenamiento_bytes"],
    "indices_bytes": final["indices_bytes"],
}

with (
    RESULTADOS / "resumen_crecimiento_mongodb.csv"
).open("w", encoding="utf-8", newline="") as archivo:

    escritor = csv.DictWriter(
        archivo, fieldnames=list(resumen)
    )

    escritor.writeheader()
    escritor.writerow(resumen)

print("\n===== CRECIMIENTO M00-M06 =====")

for clave, valor in resumen.items():
    print(f"{clave}: {valor}")


def guardar_grafica(nombre):
    plt.tight_layout()
    plt.savefig(RESULTADOS / nombre, dpi=200)
    plt.close()
    print(f"Grafica generada: {nombre}")


# Grafica 5: crecimiento MongoDB.

plt.figure(figsize=(10, 6))

series = {
    "datos_bytes": "Datos logicos",
    "almacenamiento_bytes": "Almacenamiento de documentos",
    "indices_bytes": "Indices",
    "total_bytes": "Almacenamiento total",
}

for campo, etiqueta in series.items():
    plt.plot(
        ETAPAS,
        [f[campo] / MIB for f in datos],
        marker="o",
        label=etiqueta,
    )

plt.title("DAT-21 | Crecimiento del almacenamiento MongoDB")
plt.xlabel("Medicion")
plt.ylabel("Almacenamiento (MiB)")
plt.legend()
plt.grid(alpha=0.3)

guardar_grafica("05_crecimiento_mongodb.png")


# Grafica 6: composicion final MongoDB.

plt.figure(figsize=(8, 6))

plt.pie(
    [
        final["almacenamiento_bytes"],
        final["indices_bytes"],
    ],
    labels=["Documentos", "Indices"],
    autopct="%1.2f%%",
    startangle=90,
)

plt.title("DAT-21 | Composicion del almacenamiento MongoDB")

guardar_grafica("06_composicion_mongodb.png")


# Grafica 7: comparacion descriptiva entre motores.

with (
    RESULTADOS / "mediciones_postgresql.csv"
).open(encoding="utf-8-sig", newline="") as archivo:

    postgres = {
        f["medicion"]: int(f["total_relacion_bytes"])
        for f in csv.DictReader(archivo)
        if f["nodo"] == "DAT11-N0"
    }

assert set(postgres) == set(ETAPAS)

plt.figure(figsize=(10, 6))

plt.plot(
    ETAPAS,
    [postgres[e] / MIB for e in ETAPAS],
    marker="o",
    label="PostgreSQL N0: tabla e indices",
)

plt.plot(
    ETAPAS,
    [f["total_bytes"] / MIB for f in datos],
    marker="s",
    label="MongoDB: almacenamiento e indices",
)

plt.title("DAT-21 | Comparacion descriptiva del almacenamiento")
plt.xlabel("Medicion")
plt.ylabel("Almacenamiento (MiB)")
plt.legend()
plt.grid(alpha=0.3)

plt.figtext(
    0.5,
    0.01,
    "Motores con formatos, compresion e indices diferentes.",
    ha="center",
    fontsize=9,
)

plt.subplots_adjust(bottom=0.15)

guardar_grafica("07_comparacion_motores.png")

print("\nRESULTADO: APROBADO")