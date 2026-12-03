"""Comprobar que la autorización precede a las agregaciones SQL."""

from datetime import datetime
from unittest.mock import MagicMock
from uuid import UUID
from zoneinfo import ZoneInfo

import pytest

from cafeterias_api.domain.excepciones import PermisoDenegado
from cafeterias_api.repositories import indicadores

ACTOR = UUID("30000000-0000-4000-8000-000000000101")
ESTABLECIMIENTO = UUID("20000000-0000-4000-8000-000000000101")
ZONA = ZoneInfo("America/Mexico_City")
INICIO = datetime(2026, 11, 26, tzinfo=ZONA)
FIN = datetime(2026, 12, 3, tzinfo=ZONA)


def _simular_conexion(monkeypatch, *, permitido: bool):
    conexion = MagicMock()
    cursor = MagicMock()
    conexion.__enter__.return_value = conexion
    conexion.cursor.return_value.__enter__.return_value = cursor
    cursor.fetchone.return_value = {"permitido": permitido}
    cursor.fetchall.side_effect = ([], [])
    monkeypatch.setattr(indicadores.psycopg, "connect", lambda *_args, **_kwargs: conexion)
    return cursor


def test_lecturas_parametrizadas_por_establecimiento(monkeypatch):
    cursor = _simular_conexion(monkeypatch, permitido=True)
    repo = indicadores.RepositorioIndicadoresPostgres("cadena-sintetica")
    assert repo.consultar(
        id_actor=ACTOR,
        id_establecimiento=ESTABLECIMIENTO,
        inicio=INICIO,
        fin_exclusivo=FIN,
    ) == ([], [])
    llamadas = cursor.execute.call_args_list
    assert len(llamadas) == 3
    assert llamadas[0].args[1] == (ESTABLECIMIENTO, ACTOR)
    for llamada in llamadas[1:]:
        sql, params = llamada.args
        assert "p.id_establecimiento = %s" in sql
        assert params == (ESTABLECIMIENTO, INICIO, FIN)
    assert "p.estado = 'ENTREGADO'" in llamadas[2].args[0]
    assert "LIMIT 5" in llamadas[2].args[0]


def test_rol_no_autorizado_no_ejecuta_agregaciones(monkeypatch):
    cursor = _simular_conexion(monkeypatch, permitido=False)
    repo = indicadores.RepositorioIndicadoresPostgres("cadena-sintetica")
    with pytest.raises(PermisoDenegado):
        repo.consultar(
            id_actor=ACTOR,
            id_establecimiento=ESTABLECIMIENTO,
            inicio=INICIO,
            fin_exclusivo=FIN,
        )
    assert cursor.execute.call_count == 1
