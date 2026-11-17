
import json
from decimal import Decimal
from pathlib import Path

import pytest

from cafeterias_api.etl.archivos import (
    ErrorEscrituraDatos,
    cargar_registros_csv,
    guardar_registros_csv,
    guardar_registros_json,
)
from cafeterias_api.etl.lectura_json import ErrorLecturaDatos

COLUMNAS = [
    "id_campus",
    "id_producto",
    "nombre",
    "precio",
    "disponible",
]

DATOS = [
    {
        "id_campus": "1",
        "id_producto": "1",
        "nombre": "Sandwich",
        "precio": "45.00",
        "disponible": "true",
    }
]


def test_escritura_json(tmp_path: Path) -> None:
    ruta = tmp_path / "productos.json"

    guardar_registros_json(ruta, DATOS)
    contenido = json.loads(ruta.read_text(encoding="utf-8"))

    assert contenido == DATOS


def test_json_no_serializable(tmp_path: Path) -> None:
    ruta = tmp_path / "productos.json"

    with pytest.raises(ErrorEscrituraDatos, match="JSON"):
        guardar_registros_json(
            ruta,
            [{"precio": Decimal("45.00")}],
        )

    assert not ruta.exists()


def test_escritura_y_lectura_csv(tmp_path: Path) -> None:
    ruta = tmp_path / "productos.csv"

    guardar_registros_csv(ruta, DATOS, COLUMNAS)
    resultado = cargar_registros_csv(ruta)

    assert resultado == DATOS


def test_archivo_csv_inexistente(tmp_path: Path) -> None:
    ruta = tmp_path / "no_existe.csv"

    with pytest.raises(ErrorLecturaDatos):
        cargar_registros_csv(ruta)


def test_encabezados_csv_duplicados(tmp_path: Path) -> None:
    ruta = tmp_path / "incorrecto.csv"
    ruta.write_text("id,id\n1,2", encoding="utf-8")

    with pytest.raises(ErrorLecturaDatos, match="Encabezados"):
        cargar_registros_csv(ruta)


def test_csv_con_columnas_incompletas(tmp_path: Path) -> None:
    ruta = tmp_path / "incorrecto.csv"
    ruta.write_text("id,nombre\n1", encoding="utf-8")

    with pytest.raises(ErrorLecturaDatos, match="Numero"):
        cargar_registros_csv(ruta)


def test_csv_con_columnas_sobrantes(tmp_path: Path) -> None:
    ruta = tmp_path / "incorrecto.csv"
    ruta.write_text("id,nombre\n1,Pan,extra", encoding="utf-8")

    with pytest.raises(ErrorLecturaDatos, match="Numero"):
        cargar_registros_csv(ruta)


def test_rechazar_columnas_diferentes(
    tmp_path: Path,
) -> None:
    ruta = tmp_path / "incorrecto.csv"

    with pytest.raises(ErrorEscrituraDatos, match="columnas CSV"):
        guardar_registros_csv(
            ruta,
            [{"id_producto": "1"}],
            COLUMNAS,
        )
