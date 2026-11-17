
import csv
import json
from pathlib import Path

from cafeterias_api.etl.lectura_json import ErrorLecturaDatos


class ErrorEscrituraDatos(Exception):
    """No se pudieron exportar los registros."""


def guardar_registros_json(
    ruta: Path,
    registros: list[dict[str, object]],
) -> None:
    try:
        contenido = json.dumps(
            registros,
            ensure_ascii=False,
            indent=2,
            allow_nan=False,
        )

        ruta.parent.mkdir(parents=True, exist_ok=True)

        with ruta.open("w", encoding="utf-8") as archivo:
            archivo.write(contenido)

    except (OSError, UnicodeError, TypeError, ValueError) as error:
        raise ErrorEscrituraDatos(
            "No se pudo escribir el archivo JSON"
        ) from error


def guardar_registros_csv(
    ruta: Path,
    registros: list[dict[str, str]],
    columnas: list[str],
) -> None:
    if not columnas or any(not campo.strip() for campo in columnas):
        raise ErrorEscrituraDatos("Las columnas CSV no son validas")

    if len(set(columnas)) != len(columnas):
        raise ErrorEscrituraDatos("Las columnas CSV no deben repetirse")

    if any(set(registro) != set(columnas) for registro in registros):
        raise ErrorEscrituraDatos(
            "Los registros no coinciden con las columnas CSV"
        )

    try:
        ruta.parent.mkdir(parents=True, exist_ok=True)

        with ruta.open("w", encoding="utf-8", newline="") as archivo:
            escritor = csv.DictWriter(archivo, fieldnames=columnas)
            escritor.writeheader()
            escritor.writerows(registros)

    except (OSError, UnicodeError, csv.Error) as error:
        raise ErrorEscrituraDatos(
            "No se pudo escribir el archivo CSV"
        ) from error


def cargar_registros_csv(ruta: Path) -> list[dict[str, str]]:
    try:
        with ruta.open("r", encoding="utf-8-sig", newline="") as archivo:
            lector = csv.DictReader(archivo)
            columnas = lector.fieldnames

            if (
                not columnas
                or any(not campo.strip() for campo in columnas)
                or len(set(columnas)) != len(columnas)
            ):
                raise ErrorLecturaDatos("Encabezados CSV invalidos")

            registros = list(lector)

            if any(
                None in registro
                or any(valor is None for valor in registro.values())
                for registro in registros
            ):
                raise ErrorLecturaDatos(
                    "Numero de columnas CSV incorrecto"
                )

            return registros

    except (OSError, UnicodeError, csv.Error) as error:
        raise ErrorLecturaDatos(
            "No se pudo leer el archivo CSV"
        ) from error
