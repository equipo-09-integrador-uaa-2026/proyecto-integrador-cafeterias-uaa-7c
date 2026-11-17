
import csv
from pathlib import Path

import pytest

from cafeterias_api.etl.generador_sintetico import (
    COLUMNAS_EVENTO,
    generar_eventos_csv,
    resumir_eventos_csv,
)


def test_genera_cantidad_y_encabezados(tmp_path: Path) -> None:
    ruta = tmp_path / "salida" / "eventos.csv"

    generar_eventos_csv(ruta, cantidad=7, semilla=2026)

    with ruta.open(
        encoding="utf-8", newline=""
    ) as archivo:
        lector = csv.DictReader(archivo)
        assert lector.fieldnames == COLUMNAS_EVENTO
        filas = list(lector)

    assert len(filas) == 7
    assert [
        int(fila["id_evento"]) for fila in filas
    ] == list(range(1, 8))


def test_semilla_reproduce_archivo(tmp_path: Path) -> None:
    primera = tmp_path / "a.csv"
    segunda = tmp_path / "b.csv"

    generar_eventos_csv(primera, 30, 2026)
    generar_eventos_csv(segunda, 30, 2026)

    assert primera.read_bytes() == segunda.read_bytes()


def test_semillas_diferentes_producen_datos_diferentes(
    tmp_path: Path,
) -> None:
    primera = tmp_path / "a.csv"
    segunda = tmp_path / "b.csv"

    generar_eventos_csv(primera, 30, 1)
    generar_eventos_csv(segunda, 30, 2)

    assert primera.read_bytes() != segunda.read_bytes()


def test_distribucion_impar(tmp_path: Path) -> None:
    ruta = tmp_path / "eventos.csv"

    generar_eventos_csv(ruta, 5, 3)

    assert resumir_eventos_csv(ruta) == (
        5,
        {1: 3, 2: 2},
    )


def test_relaciones_y_datos_sinteticos(
    tmp_path: Path,
) -> None:
    ruta = tmp_path / "eventos.csv"
    generar_eventos_csv(ruta, 40, 2026)

    productos_validos = {
        1: {(10, 1), (10, 2)},
        2: {(20, 1)},
    }

    with ruta.open(
        encoding="utf-8", newline=""
    ) as archivo:
        for fila in csv.DictReader(archivo):
            campus = int(fila["id_campus"])

            producto = (
                int(fila["id_establecimiento"]),
                int(fila["id_producto"]),
            )

            assert producto in productos_validos[campus]
            assert 20 <= int(fila["duracion_ms"]) <= 3000
            assert fila["resultado"] in {"ok", "error"}


@pytest.mark.parametrize("cantidad", [0, -5, True])
def test_rechaza_cantidad_invalida(
    tmp_path: Path,
    cantidad: int,
) -> None:
    with pytest.raises(ValueError, match="cantidad"):
        generar_eventos_csv(
            tmp_path / "no.csv",
            cantidad,
            2026,
        )


def test_rechaza_semilla_no_entera(tmp_path: Path) -> None:
    with pytest.raises(ValueError, match="semilla"):
        generar_eventos_csv(
            tmp_path / "no.csv",
            10,
            "texto",  # type: ignore[arg-type]
        )


def test_rechaza_encabezados_invalidos(
    tmp_path: Path,
) -> None:
    ruta = tmp_path / "incorrecto.csv"
    ruta.write_text("campo\n1\n", encoding="utf-8")

    with pytest.raises(ValueError, match="Encabezados"):
        resumir_eventos_csv(ruta)


def test_rechaza_fila_incompleta(tmp_path: Path) -> None:
    ruta = tmp_path / "incompleto.csv"

    ruta.write_text(
        ",".join(COLUMNAS_EVENTO) + "\n1\n",
        encoding="utf-8",
    )

    with pytest.raises(ValueError, match="incompleta"):
        resumir_eventos_csv(ruta)


def test_genera_cien_mil_eventos(tmp_path: Path) -> None:
    ruta = tmp_path / "eventos.csv"

    generar_eventos_csv(
        ruta,
        cantidad=100_000,
        semilla=2026,
    )

    total, por_campus = resumir_eventos_csv(ruta)

    assert total == 100_000
    assert por_campus == {
        1: 50_000,
        2: 50_000,
    }
