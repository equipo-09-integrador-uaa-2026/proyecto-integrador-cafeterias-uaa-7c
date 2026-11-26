
"""Preparacion reproducible de eventos sinteticos para MongoDB."""

from collections.abc import Iterator
from pathlib import Path

import pandas as pd

from cafeterias_api.etl.generador_sintetico import (
    COLUMNAS_EVENTO,
    TIPOS_EVENTO,
)
from cafeterias_api.repositories.mongodb import (
    RepositorioEventosMongo,
)

CAMPOS_ENTEROS = (
    "id_evento",
    "id_campus",
    "id_establecimiento",
    "id_producto",
    "duracion_ms",
)

RESULTADOS_VALIDOS = {"ok", "error"}


def leer_lotes_eventos(
    ruta: Path,
    tamano_lote: int = 1000,
) -> Iterator[list[dict]]:
    """Leer CSV en bloques y convertir filas a documentos MongoDB."""

    if not ruta.is_file():
        raise FileNotFoundError(ruta)

    if type(tamano_lote) is not int or tamano_lote <= 0:
        raise ValueError("El tamano del lote debe ser positivo")

    lector = pd.read_csv(
        ruta,
        dtype=str,
        keep_default_na=False,
        chunksize=tamano_lote,
    )

    for lote in lector:
        if lote.columns.tolist() != COLUMNAS_EVENTO:
            raise ValueError("Encabezados de eventos invalidos")

        lote = lote.apply(lambda columna: columna.str.strip())

        if lote.isna().any().any() or (lote == "").any().any():
            raise ValueError("Hay campos vacios o incompletos")

        for campo in CAMPOS_ENTEROS:
            if not lote[campo].str.fullmatch(r"[0-9]+").all():
                raise ValueError(f"Campo numerico invalido: {campo}")

            lote[campo] = lote[campo].map(int)

        for campo in CAMPOS_ENTEROS[:-1]:
            if (lote[campo] <= 0).any():
                raise ValueError(f"Identificador no positivo: {campo}")

        if (lote["duracion_ms"] < 0).any():
            raise ValueError("La duracion no puede ser negativa")

        if not lote["tipo_evento"].isin(TIPOS_EVENTO).all():
            raise ValueError("Tipo de evento desconocido")

        if not lote["resultado"].isin(RESULTADOS_VALIDOS).all():
            raise ValueError("Resultado de evento desconocido")

        if not lote["fecha_hora_utc"].str.endswith("Z").all():
            raise ValueError("Las fechas deben indicar UTC mediante Z")

        fechas = pd.to_datetime(
            lote["fecha_hora_utc"],
            format="ISO8601",
            utc=True,
            errors="coerce",
        )

        if fechas.isna().any():
            raise ValueError("Fecha de evento invalida")

        documentos = []

        for fila, fecha in zip(
            lote.to_dict(orient="records"),
            fechas,
            strict=True,
        ):
            documentos.append(
                {
                    "id_evento": int(fila["id_evento"]),
                    "fecha_hora_utc": fecha.to_pydatetime(),
                    "id_campus": int(fila["id_campus"]),
                    "id_establecimiento": int(
                        fila["id_establecimiento"]
                    ),
                    "id_producto": int(fila["id_producto"]),
                    "tipo_evento": fila["tipo_evento"],
                    "duracion_ms": int(fila["duracion_ms"]),
                    "resultado": fila["resultado"],
                }
            )

        yield documentos


def validar_archivo_eventos(
    ruta: Path,
    tamano_lote: int = 1000,
) -> int:
    """Validar todo el archivo antes de comenzar las escrituras."""

    identificadores = set()
    total = 0

    for documentos in leer_lotes_eventos(ruta, tamano_lote):
        for documento in documentos:
            identificador = documento["id_evento"]

            if identificador in identificadores:
                raise ValueError(
                    f"Evento duplicado en CSV: {identificador}"
                )

            identificadores.add(identificador)
            total += 1

    if total == 0:
        raise ValueError("El CSV no contiene eventos")

    return total


def importar_eventos_csv(
    repositorio: RepositorioEventosMongo,
    ruta: Path,
    tamano_lote: int = 1000,
) -> tuple[int, int, int]:
    """Validar primero, despues importar por lotes.

    Retorna: total procesado, nuevos y existentes.
    """

    total = validar_archivo_eventos(ruta, tamano_lote)

    nuevos = 0
    existentes = 0

    for documentos in leer_lotes_eventos(ruta, tamano_lote):
        insertados, coincidentes = repositorio.guardar_lote(
            documentos
        )

        nuevos += insertados
        existentes += coincidentes

    return total, nuevos, existentes
