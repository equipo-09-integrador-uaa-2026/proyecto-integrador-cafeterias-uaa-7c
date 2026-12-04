"""DAT-21: Analisis de crecimiento del almacenamiento PostgreSQL."""

import csv
from collections import defaultdict
from pathlib import Path

import matplotlib

matplotlib.use("Agg")

import matplotlib.pyplot as plt

RAIZ = Path(__file__).resolve().parents[3]
RESULTADOS = RAIZ / "docs/ingenieria/resultados/dat21"
ARCHIVO = RESULTADOS / "mediciones_postgresql.csv"
MIB = 1024**2

NODOS = [
    "DAT11-N0",
    "DAT11-N1",
    "DAT11-N2",
    "DAT11-N3",
    "DAT17-N1",
    "DAT17-N1R",
]

ETAPAS = ["M00", "M01", "M02", "M03", "M04", "M05", "M06"]

CAMPOS = [
    "registros",
    "bd_bytes",
    "tabla_bytes",
    "tabla_completa_bytes",
    "indices_bytes",
    "total_relacion_bytes",
]

with ARCHIVO.open(encoding="utf-8-sig", newline="") as archivo:
    datos = list(csv.DictReader(archivo))

mediciones = defaultdict(dict)

for fila in datos:
    nodo = fila["nodo"]
    etapa = fila["medicion"]

    if nodo not in NODOS or etapa not in ETAPAS:
        raise ValueError(f"Medicion desconocida: {nodo}, {etapa}")

    if etapa in mediciones[nodo]:
        raise ValueError(f"Medicion duplicada: {nodo}, {etapa}")

    for campo in CAMPOS:
        fila[campo] = int(fila[campo])

    mediciones[nodo][etapa] = fila

assert len(datos) == 42

for nodo in NODOS:
    assert set(mediciones[nodo]) == set(ETAPAS)

totales_esperados = [0, 10000, 25000, 50000, 75000, 100000, 100000]

for etapa, total in zip(ETAPAS, totales_esperados):
    for nodo in NODOS:
        actual = mediciones[nodo][etapa]["registros"]

        if nodo in ["DAT11-N1", "DAT11-N2", "DAT11-N3"]:
            campus = int(nodo[-1])
            esperado = max(0, (total - campus) // 3 + 1)
        else:
            esperado = total

        assert actual == esperado, (
            f"Conteo incorrecto: {etapa} {nodo}"
        )

        fila = mediciones[nodo][etapa]
        assert (
            fila["tabla_completa_bytes"] + fila["indices_bytes"]
            == fila["total_relacion_bytes"]
        )

    suma = sum(
        mediciones[nodo][etapa]["registros"]
        for nodo in ["DAT11-N1", "DAT11-N2", "DAT11-N3"]
    )

    assert suma == total

print("===== DAT-21: VALIDACION DE MEDICIONES =====")
print(f"Mediciones: {len(datos)}/42")
print(f"Nodos: {len(NODOS)}/6")
print(f"Etapas: {len(ETAPAS)}/7")
print("Distribucion de registros: CORRECTA")
print("Consistencia de metricas: CORRECTA")

# Consolidacion de crecimiento.
resumen = []

for nodo in NODOS:
    inicial = mediciones[nodo]["M00"]
    final = mediciones[nodo]["M06"]

    bytes_iniciales = inicial["total_relacion_bytes"]
    bytes_finales = final["total_relacion_bytes"]
    crecimiento = bytes_finales - bytes_iniciales

    porcentaje = (
        crecimiento / bytes_iniciales * 100
        if bytes_iniciales
        else None
    )

    resumen.append(
        {
            "nodo": nodo,
            "registros_finales": final["registros"],
            "bd_inicial_bytes": inicial["bd_bytes"],
            "bd_final_bytes": final["bd_bytes"],
            "crecimiento_bd_bytes": (
                final["bd_bytes"] - inicial["bd_bytes"]
            ),
            "relacion_inicial_bytes": bytes_iniciales,
            "relacion_final_bytes": bytes_finales,
            "crecimiento_relacion_bytes": crecimiento,
            "crecimiento_relacion_mib": round(crecimiento / MIB, 4),
            "crecimiento_porcentaje": (
                round(porcentaje, 2)
                if porcentaje is not None
                else ""
            ),
            "tabla_final_bytes": final["tabla_completa_bytes"],
            "indices_final_bytes": final["indices_bytes"],
        }
    )

with (RESULTADOS / "resumen_crecimiento_postgresql.csv").open(
    "w", encoding="utf-8", newline=""
) as archivo:
    escritor = csv.DictWriter(
        archivo, fieldnames=list(resumen[0])
    )
    escritor.writeheader()
    escritor.writerows(resumen)

print("\n===== CRECIMIENTO M00-M06 =====")

for fila in resumen:
    print(
        f"{fila['nodo']}: "
        f"{fila['crecimiento_relacion_bytes']} bytes | "
        f"{fila['crecimiento_relacion_mib']:.4f} MiB | "
        f"{fila['crecimiento_porcentaje']} %"
    )

# Comparacion primario-replica.
comparaciones = []

print("\n===== COMPARACION PRIMARIO-REPLICA =====")

for etapa in ETAPAS:
    primario = mediciones["DAT17-N1"][etapa]
    replica = mediciones["DAT17-N1R"][etapa]

    diferencia = (
        primario["total_relacion_bytes"]
        - replica["total_relacion_bytes"]
    )

    comparaciones.append(
        {
            "medicion": etapa,
            "registros_primario": primario["registros"],
            "registros_replica": replica["registros"],
            "primario_bytes": primario["total_relacion_bytes"],
            "replica_bytes": replica["total_relacion_bytes"],
            "diferencia_relacion_bytes": diferencia,
            "diferencia_bd_bytes": (
                primario["bd_bytes"] - replica["bd_bytes"]
            ),
        }
    )

    print(f"{etapa}: diferencia = {diferencia} bytes")

with (RESULTADOS / "comparacion_replicacion.csv").open(
    "w", encoding="utf-8", newline=""
) as archivo:
    escritor = csv.DictWriter(
        archivo, fieldnames=list(comparaciones[0])
    )
    escritor.writeheader()
    escritor.writerows(comparaciones)


def guardar_grafica(nombre):
    plt.tight_layout()
    plt.savefig(RESULTADOS / nombre, dpi=200)
    plt.close()
    print(f"Grafica generada: {nombre}")


# Grafica 1: crecimiento por fragmento.
plt.figure(figsize=(10, 6))

for nodo in ["DAT11-N0", "DAT11-N1", "DAT11-N2", "DAT11-N3"]:
    valores = [
        mediciones[nodo][etapa]["total_relacion_bytes"] / MIB
        for etapa in ETAPAS
    ]

    plt.plot(ETAPAS, valores, marker="o", label=nodo)

plt.title("DAT-21 | Crecimiento de almacenamiento por fragmento")
plt.xlabel("Medicion")
plt.ylabel("Tabla e indices (MiB)")
plt.legend()
plt.grid(alpha=0.3)

guardar_grafica("01_crecimiento_fragmentos.png")

# Grafica 2: primario y replica.
plt.figure(figsize=(10, 6))

for nodo, estilo in [("DAT17-N1", "-"), ("DAT17-N1R", "--")]:
    valores = [
        mediciones[nodo][etapa]["total_relacion_bytes"] / MIB
        for etapa in ETAPAS
    ]

    plt.plot(
        ETAPAS,
        valores,
        linestyle=estilo,
        marker="o",
        label=nodo,
    )

plt.title("DAT-21 | Crecimiento del primario y la replica")
plt.xlabel("Medicion")
plt.ylabel("Tabla e indices (MiB)")
plt.legend()
plt.grid(alpha=0.3)

guardar_grafica("02_crecimiento_replicacion.png")

# Grafica 3: composicion del almacenamiento final.
plt.figure(figsize=(10, 6))

tablas = [
    mediciones[nodo]["M06"]["tabla_completa_bytes"] / MIB
    for nodo in NODOS
]

indices = [
    mediciones[nodo]["M06"]["indices_bytes"] / MIB
    for nodo in NODOS
]

plt.bar(NODOS, tablas, label="Tabla y estructuras auxiliares")
plt.bar(NODOS, indices, bottom=tablas, label="Indices")

plt.title("DAT-21 | Composicion del almacenamiento final")
plt.ylabel("Almacenamiento (MiB)")
plt.xticks(rotation=25)
plt.legend()

guardar_grafica("03_composicion_almacenamiento.png")

# Grafica 4: crecimiento de las bases completas.
plt.figure(figsize=(10, 6))

for nodo in NODOS:
    valores = [
        mediciones[nodo][etapa]["bd_bytes"] / MIB
        for etapa in ETAPAS
    ]

    plt.plot(ETAPAS, valores, marker="o", label=nodo)

plt.title("DAT-21 | Tamano total de las bases de datos")
plt.xlabel("Medicion")
plt.ylabel("Base de datos (MiB)")
plt.legend()
plt.grid(alpha=0.3)

guardar_grafica("04_crecimiento_bases_datos.png")

print("\nRESULTADO: APROBADO")