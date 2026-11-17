
from pathlib import Path

import pandas as pd
import pytest

from cafeterias_api.etl.limpieza import (
    COLUMNAS,
    limpiar_catalogo,
    normalizar_precio,
)

RUTA_EJEMPLO = (
    Path(__file__).resolve().parents[1]
    / "examples"
    / "catalogo_sucio.csv"
)


@pytest.fixture
def resultado_demo() -> tuple[pd.DataFrame, dict[str, int]]:
    with RUTA_EJEMPLO.open(
        "r", encoding="utf-8-sig", newline=""
    ) as archivo:
        tabla = pd.read_csv(
            archivo, dtype=str, keep_default_na=False
        )

    return limpiar_catalogo(tabla)


def test_conteo_de_filas(
    resultado_demo: tuple[pd.DataFrame, dict[str, int]],
) -> None:
    limpio, resumen = resultado_demo

    assert resumen["entrada"] == 10
    assert resumen["validos"] == 4
    assert resumen["descartados"] == 6
    assert len(limpio) == 4


def test_motivos_de_descarte(
    resultado_demo: tuple[pd.DataFrame, dict[str, int]],
) -> None:
    _, resumen = resultado_demo

    assert resumen["faltante"] == 1
    assert resumen["id_invalido"] == 1
    assert resumen["precio_invalido"] == 2
    assert resumen["disponibilidad_invalida"] == 1
    assert resumen["duplicado"] == 1


def test_normalizar_nombre(
    resultado_demo: tuple[pd.DataFrame, dict[str, int]],
) -> None:
    limpio, _ = resultado_demo

    assert limpio.iloc[0]["nombre"] == "Sandwich de prueba"
    assert limpio.iloc[3]["nombre"] == "Cafe de prueba"


def test_normalizar_precio_y_disponibilidad(
    resultado_demo: tuple[pd.DataFrame, dict[str, int]],
) -> None:
    limpio, _ = resultado_demo

    assert limpio.iloc[3]["precio"] == "27.00"
    assert limpio["disponible"].tolist() == [
        "true", "true", "false", "true"
    ]


def test_ids_locales_distintos_campus(
    resultado_demo: tuple[pd.DataFrame, dict[str, int]],
) -> None:
    limpio, _ = resultado_demo

    claves = limpio.loc[
        limpio["id_producto"].eq("1"), "id_campus"
    ].tolist()

    assert claves == ["1", "2"]


def test_faltan_columnas() -> None:
    with pytest.raises(ValueError, match="Faltan columnas"):
        limpiar_catalogo(pd.DataFrame([{"nombre": "Pan"}]))


@pytest.mark.parametrize(
    "precio",
    ["NaN", "Infinity", "-1.00", "12.345"],
)
def test_precio_invalido(precio: str) -> None:
    assert normalizar_precio(precio) is None


@pytest.mark.parametrize(
    ("precio", "esperado"),
    [
        ("0", "0.00"),
        ("45.00", "45.00"),
        ("45.000", "45.00"),
    ],
)
def test_precio_valido(precio: str, esperado: str) -> None:
    assert normalizar_precio(precio) == esperado


def test_nulos_se_descartan() -> None:
    tabla = pd.DataFrame([dict.fromkeys(COLUMNAS)])

    limpio, resumen = limpiar_catalogo(tabla)

    assert limpio.empty
    assert resumen["faltante"] == 1


def test_tabla_vacia() -> None:
    tabla = pd.DataFrame(columns=COLUMNAS)

    limpio, resumen = limpiar_catalogo(tabla)

    assert limpio.empty
    assert resumen["entrada"] == 0
