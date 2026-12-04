"""Comprobar tres graficas Matplotlib creadas desde registros operativos."""

from decimal import Decimal
from uuid import UUID

import pandas as pd
import pytest

from cafeterias_api.domain.models import Alimento, Campus, Establecimiento
from cafeterias_api.etl.graficas_catalogo_postgresql import (
    analizar_catalogo,
    generar_graficas_catalogo,
)

ESTABLECIMIENTO = UUID("20000000-0000-4000-8000-000000000101")
CAFETERIA = UUID("10000000-0000-4000-8000-000000000101")
PRODUCTO = UUID("50000000-0000-4000-8000-000000000101")


def test_analisis_usa_campus_establecimientos_y_precios() -> None:
    campus = [Campus(1, "Campus Central"), Campus(2, "Posta Zootécnica")]
    establecimientos = [
        Establecimiento(ESTABLECIMIENTO, CAFETERIA, 1, "Comedor")
    ]
    alimentos = [
        Alimento(PRODUCTO, ESTABLECIMIENTO, 1, "Molletes", Decimal("35.50"), True),
        Alimento(UUID(int=502), ESTABLECIMIENTO, 1, "Torta", Decimal("40.00"), False),
    ]
    resumen = analizar_catalogo(campus, establecimientos, alimentos)

    assert resumen["campus"].tolist() == ["Campus Central", "Posta Zootécnica"]
    assert resumen["establecimientos_activos"].tolist() == [1, 0]
    assert resumen["productos_disponibles"].tolist() == [1, 0]
    assert resumen["productos_no_disponibles"].tolist() == [1, 0]
    assert resumen["precio_medio_disponibles_mxn"].iloc[0] == pytest.approx(35.5)
    assert pd.isna(resumen["precio_medio_disponibles_mxn"].iloc[1])


def test_genera_tres_png_y_resumen_reproducible(tmp_path) -> None:
    resumen = analizar_catalogo(
        [Campus(1, "Campus Central")],
        [Establecimiento(ESTABLECIMIENTO, CAFETERIA, 1, "Comedor")],
        [Alimento(PRODUCTO, ESTABLECIMIENTO, 1, "Molletes", Decimal("35.50"))],
    )
    archivos = generar_graficas_catalogo(resumen, tmp_path)

    assert len(archivos) == 3
    assert all(archivo.is_file() for archivo in archivos)
    assert all(archivo.read_bytes().startswith(b"\x89PNG") for archivo in archivos)
    tabla = pd.read_csv(tmp_path / "resumen_catalogo.csv")
    assert tabla.loc[0, "productos_disponibles"] == 1


def test_catalogo_sin_productos_no_inventa_precios(tmp_path) -> None:
    resumen = analizar_catalogo([Campus(1, "Campus Central")], [], [])
    assert resumen["productos_disponibles"].tolist() == [0]
    assert pd.isna(resumen["precio_medio_disponibles_mxn"].iloc[0])

    archivos = generar_graficas_catalogo(resumen, tmp_path)
    assert len(archivos) == 3


def test_sin_campus_no_genera_datos() -> None:
    with pytest.raises(ValueError, match="no devolvio campus"):
        analizar_catalogo([], [], [])
