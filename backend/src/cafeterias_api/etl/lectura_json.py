
import json
import logging
from pathlib import Path

logger = logging.getLogger(__name__)


class ErrorLecturaDatos(Exception):
    """Error al importar datos desde un archivo."""


def cargar_registros_json(ruta: Path) -> list[dict[str, object]]:
    try:
        with ruta.open("r", encoding="utf-8") as archivo:
            datos = json.load(archivo)

    except (OSError, UnicodeError, json.JSONDecodeError) as error:
        raise ErrorLecturaDatos(
            "No se pudo leer el archivo JSON"
        ) from error

    else:
        if not isinstance(datos, list) or not all(
            isinstance(registro, dict) for registro in datos
        ):
            raise ErrorLecturaDatos(
                "El JSON debe contener una lista de objetos"
            )

        return datos

    finally:
        logger.debug(
            "Intento de lectura JSON finalizado: %s",
            ruta.name,
        )
