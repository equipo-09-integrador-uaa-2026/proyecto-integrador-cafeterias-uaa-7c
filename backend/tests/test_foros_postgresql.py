
"""Pruebas de consultas SQL de foros."""

from unittest.mock import MagicMock
from uuid import UUID

import pytest

from cafeterias_api.domain.excepciones import (
    ClasificacionCampusInvalida,
    ForoNoEncontrado,
    PreguntaNoEncontrada,
)
from cafeterias_api.domain.foros import ForoResumen
from cafeterias_api.repositories.foros import (
    RepositorioForosPostgres,
)

FORO = UUID("10000000-0000-4000-8000-000000000001")
PREGUNTA = UUID("20000000-0000-4000-8000-000000000001")


def simular_cursor(monkeypatch):
    conexion = MagicMock()
    cursor = (
        conexion.__enter__
        .return_value.cursor
        .return_value.__enter__
        .return_value
    )

    monkeypatch.setattr(
        "cafeterias_api.repositories.foros.psycopg.connect",
        lambda *args, **kwargs: conexion,
    )

    return cursor


def test_listado_con_foro_general(monkeypatch) -> None:
    cursor = simular_cursor(monkeypatch)

    cursor.fetchall.return_value = [{
        "id_foro": FORO,
        "id_establecimiento": None,
        "nombre_establecimiento": None,
        "id_campus": None,
    }]

    repositorio = RepositorioForosPostgres("dsn-prueba")

    resultado = repositorio.listar_foros()

    assert len(resultado) == 1
    assert resultado[0].id_foro == FORO
    assert resultado[0].id_establecimiento is None

    consulta = cursor.execute.call_args.args[0]
    assert "FROM foro AS f" in consulta
    assert "e.activo = TRUE" in consulta


def test_foro_no_encontrado(monkeypatch) -> None:
    cursor = simular_cursor(monkeypatch)
    cursor.fetchone.return_value = None

    repositorio = RepositorioForosPostgres("dsn-prueba")

    with pytest.raises(ForoNoEncontrado):
        repositorio.obtener_foro(FORO)

    _, parametros = cursor.execute.call_args.args
    assert parametros == (FORO,)


def test_filtro_campus_rechazado_en_foro_particular(
    monkeypatch,
) -> None:
    repositorio = RepositorioForosPostgres("dsn-prueba")

    monkeypatch.setattr(
        repositorio,
        "obtener_foro",
        lambda _: ForoResumen(
            id_foro=FORO,
            id_establecimiento=UUID(
                "50000000-0000-4000-8000-000000000001"
            ),
            nombre_establecimiento="Establecimiento DEMO",
            id_campus=1,
        ),
    )

    with pytest.raises(ClasificacionCampusInvalida):
        repositorio.listar_preguntas(FORO, 1)


def test_consulta_preguntas_parametrizada(monkeypatch) -> None:
    cursor = simular_cursor(monkeypatch)
    cursor.fetchall.return_value = []

    repositorio = RepositorioForosPostgres("dsn-prueba")

    monkeypatch.setattr(
        repositorio,
        "obtener_foro",
        lambda _: ForoResumen(
            id_foro=FORO,
            id_establecimiento=None,
            nombre_establecimiento=None,
            id_campus=None,
        ),
    )

    resultado = repositorio.listar_preguntas(FORO, 1)

    assert resultado == []

    consulta, parametros = cursor.execute.call_args.args

    assert "FROM pregunta AS p" in consulta
    assert parametros == (FORO, 1, 1)
    assert "LIMIT 100" in consulta


def test_respuestas_rechazan_pregunta_inexistente(
    monkeypatch,
) -> None:
    cursor = simular_cursor(monkeypatch)
    cursor.fetchone.return_value = None

    repositorio = RepositorioForosPostgres("dsn-prueba")

    with pytest.raises(PreguntaNoEncontrada):
        repositorio.listar_respuestas(PREGUNTA)

    assert cursor.execute.call_count == 1
