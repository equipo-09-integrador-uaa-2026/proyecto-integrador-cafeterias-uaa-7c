
import logging
from pathlib import Path

import pytest

from cafeterias_api.etl.lectura_json import (
    ErrorLecturaDatos,
    cargar_registros_json,
)


def test_leer_json_valido(tmp_path: Path) -> None:
    ruta = tmp_path / "productos.json"
    ruta.write_text(
        '[{"nombre": "Sandwich", "disponible": true}]',
        encoding="utf-8",
    )

    datos = cargar_registros_json(ruta)

    assert len(datos) == 1
    assert datos[0]["nombre"] == "Sandwich"
    assert datos[0]["disponible"] is True


def test_archivo_inexistente(tmp_path: Path) -> None:
    ruta = tmp_path / "no_existe.json"

    with pytest.raises(ErrorLecturaDatos, match="No se pudo leer"):
        cargar_registros_json(ruta)


def test_json_malformado(tmp_path: Path) -> None:
    ruta = tmp_path / "incorrecto.json"
    ruta.write_text("{contenido invalido", encoding="utf-8")

    with pytest.raises(ErrorLecturaDatos, match="No se pudo leer"):
        cargar_registros_json(ruta)


@pytest.mark.parametrize(
    "contenido",
    ['{"nombre": "Sandwich"}', '[1, 2, 3]'],
)
def test_estructura_json_invalida(
    tmp_path: Path,
    contenido: str,
) -> None:
    ruta = tmp_path / "estructura.json"
    ruta.write_text(contenido, encoding="utf-8")

    with pytest.raises(ErrorLecturaDatos, match="lista de objetos"):
        cargar_registros_json(ruta)


def test_finally_se_ejecuta_ante_error(
    tmp_path: Path,
    caplog: pytest.LogCaptureFixture,
) -> None:
    ruta = tmp_path / "inexistente.json"

    with caplog.at_level(
        logging.DEBUG,
        logger="cafeterias_api.etl.lectura_json",
    ), pytest.raises(ErrorLecturaDatos):
        cargar_registros_json(ruta)

    assert "Intento de lectura JSON finalizado" in caplog.text
