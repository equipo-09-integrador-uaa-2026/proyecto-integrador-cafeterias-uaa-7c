
"""Pruebas de procesamiento y visualizacion analitica."""

import csv
from unittest.mock import MagicMock

import pytest

from cafeterias_api.etl.analitica_mongodb import (
    importar_eventos_csv,
    leer_lotes_eventos,
    validar_archivo_eventos,
)
from cafeterias_api.etl.generador_sintetico import (
    COLUMNAS_EVENTO,
)
from cafeterias_api.etl.graficas_mongodb import (
    generar_graficas,
)
from cafeterias_api.repositories.mongodb import (
    RepositorioEventosMongo,
)


def crear_evento(identificador: int) -> dict:
    return {
        "id_evento": identificador,
        "fecha_hora_utc": "2026-11-01T00:00:00Z",
        "id_campus": 1,
        "id_establecimiento": 10,
        "id_producto": 1,
        "tipo_evento": "consulta_menu",
        "duracion_ms": 150,
        "resultado": "ok",
    }


def crear_csv(ruta, eventos: list[dict]) -> None:
    with ruta.open(
        "w",
        encoding="utf-8",
        newline="",
    ) as archivo:
        escritor = csv.DictWriter(
            archivo,
            fieldnames=COLUMNAS_EVENTO,
        )
        escritor.writeheader()
        escritor.writerows(eventos)


def test_validar_csv_correcto(tmp_path) -> None:
    ruta = tmp_path / "eventos.csv"

    crear_csv(
        ruta,
        [crear_evento(1), crear_evento(2)],
    )

    assert validar_archivo_eventos(ruta) == 2

    lotes = list(
        leer_lotes_eventos(
            ruta,
            tamano_lote=1,
        )
    )

    assert len(lotes) == 2
    assert lotes[0][0]["id_evento"] == 1
    assert lotes[0][0]["duracion_ms"] == 150
    assert lotes[0][0]["fecha_hora_utc"].tzinfo is not None


def test_rechazar_eventos_duplicados(tmp_path) -> None:
    ruta = tmp_path / "duplicados.csv"

    crear_csv(
        ruta,
        [crear_evento(1), crear_evento(1)],
    )

    with pytest.raises(ValueError, match="duplicado"):
        validar_archivo_eventos(ruta)


def test_rechazar_fecha_invalida(tmp_path) -> None:
    ruta = tmp_path / "fecha.csv"

    evento = crear_evento(1)
    evento["fecha_hora_utc"] = "fecha-invalida"

    crear_csv(ruta, [evento])

    with pytest.raises(ValueError, match="UTC|Fecha"):
        validar_archivo_eventos(ruta)


def test_rechazar_tipo_evento_invalido(tmp_path) -> None:
    ruta = tmp_path / "tipo.csv"

    evento = crear_evento(1)
    evento["tipo_evento"] = "evento_desconocido"

    crear_csv(ruta, [evento])

    with pytest.raises(ValueError, match="Tipo"):
        validar_archivo_eventos(ruta)


def test_importar_eventos_por_lotes(tmp_path) -> None:
    ruta = tmp_path / "eventos.csv"

    crear_csv(
        ruta,
        [
            crear_evento(1),
            crear_evento(2),
            crear_evento(3),
        ],
    )

    repositorio = MagicMock()

    repositorio.guardar_lote.side_effect = [
        (2, 0),
        (1, 0),
    ]

    resultado = importar_eventos_csv(
        repositorio,
        ruta,
        tamano_lote=2,
    )

    assert resultado == (3, 3, 0)
    assert repositorio.guardar_lote.call_count == 2


def test_repositorio_guarda_lote_sin_duplicar(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    cliente = MagicMock()

    monkeypatch.setattr(
        "cafeterias_api.repositories.mongodb.MongoClient",
        lambda *args, **kwargs: cliente,
    )

    coleccion = (
        cliente.__getitem__
        .return_value.__getitem__
        .return_value
    )

    coleccion.bulk_write.return_value.upserted_count = 1
    coleccion.bulk_write.return_value.matched_count = 1

    repositorio = RepositorioEventosMongo(
        "mongodb://localhost:27018"
    )

    resultado = repositorio.guardar_lote(
        [crear_evento(1), crear_evento(2)]
    )

    assert resultado == (1, 1)
    coleccion.bulk_write.assert_called_once()

    operaciones = coleccion.bulk_write.call_args.args[0]

    assert len(operaciones) == 2

    repositorio.cerrar()


def test_generar_tres_graficas_png(tmp_path) -> None:
    eventos = [
        {"_id": "consulta_menu", "total": 10},
        {"_id": "consulta_producto", "total": 5},
    ]

    campus = [
        {"_id": 1, "total": 10, "exitos": 8},
        {"_id": 2, "total": 5, "exitos": 4},
    ]

    duraciones = [
        {"_id": "consulta_menu", "promedio_ms": 130.0},
        {"_id": "consulta_producto", "promedio_ms": 250.0},
    ]

    archivos = generar_graficas(
        eventos,
        campus,
        duraciones,
        tmp_path,
    )

    assert len(archivos) == 3

    for archivo in archivos:
        assert archivo.is_file()
        assert archivo.stat().st_size > 0
        assert archivo.read_bytes().startswith(b"\x89PNG")


def test_rechazar_graficas_sin_datos(tmp_path) -> None:
    with pytest.raises(ValueError, match="datos"):
        generar_graficas(
            [],
            [],
            [],
            tmp_path,
        )


def test_procesar_eventos_de_tres_campus(tmp_path) -> None:
    ruta = tmp_path / "tres_campus.csv"

    eventos = [
        crear_evento(1),
        crear_evento(2),
        crear_evento(3),
    ]

    for indice, evento in enumerate(eventos, start=1):
        evento["id_campus"] = indice

    crear_csv(ruta, eventos)

    documentos = [
        documento
        for lote in leer_lotes_eventos(ruta)
        for documento in lote
    ]

    assert len(documentos) == 3
    assert {
        documento["id_campus"]
        for documento in documentos
    } == {1, 2, 3}


def test_generar_grafica_con_tres_campus(tmp_path) -> None:
    archivos = generar_graficas(
        eventos_tipo=[
            {"_id": "consulta_menu", "total": 30},
        ],
        resultados_campus=[
            {"_id": 1, "total": 10, "exitos": 9},
            {"_id": 2, "total": 10, "exitos": 8},
            {"_id": 3, "total": 10, "exitos": 7},
        ],
        duraciones_tipo=[
            {"_id": "consulta_menu", "promedio_ms": 150.0},
        ],
        carpeta=tmp_path,
    )

    assert len(archivos) == 3
    assert all(archivo.is_file() for archivo in archivos)
