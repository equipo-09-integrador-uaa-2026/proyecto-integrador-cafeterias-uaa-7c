
"""Pruebas de validacion y seguridad de documentos MongoDB."""

from datetime import datetime
from unittest.mock import MagicMock

import pytest
from pydantic import ValidationError

from cafeterias_api.repositories.mongodb import RepositorioEventosMongo
from cafeterias_api.schemas.eventos import EventoConsultaDocumento


def evento_valido() -> dict:
    return {
        "id_evento": 1,
        "fecha_hora_utc": "2026-11-01T00:00:00Z",
        "id_campus": 1,
        "id_establecimiento": 10,
        "id_producto": 1,
        "tipo_evento": "consulta_menu",
        "duracion_ms": 150,
        "resultado": "ok",
    }


def preparar_repositorio(
    monkeypatch: pytest.MonkeyPatch,
) -> tuple[RepositorioEventosMongo, MagicMock]:
    cliente = MagicMock()

    monkeypatch.setattr(
        "cafeterias_api.repositories.mongodb.MongoClient",
        lambda *args, **kwargs: cliente,
    )

    repositorio = RepositorioEventosMongo(
        "mongodb://localhost:27018"
    )

    coleccion = (
        cliente.__getitem__
        .return_value.__getitem__
        .return_value
    )

    return repositorio, coleccion


@pytest.mark.parametrize(
    "cambios",
    [
        {"$where": "true"},
        {"$set": {"resultado": "ok"}},
        {"resultado.$ne": "ok"},
        {"id_evento": {"$gt": 0}},
        {"resultado": {"$ne": "error"}},
    ],
)
def test_rechazar_operadores_nosql(
    monkeypatch: pytest.MonkeyPatch,
    cambios: dict,
) -> None:
    repositorio, coleccion = preparar_repositorio(
        monkeypatch
    )

    malicioso = {**evento_valido(), **cambios}

    with pytest.raises(ValidationError):
        repositorio.guardar_lote(
            [evento_valido(), malicioso]
        )

    # Un documento invalido impide escribir el lote.
    coleccion.bulk_write.assert_not_called()


def test_documento_valido_se_normaliza() -> None:
    documento = EventoConsultaDocumento.model_validate(
        evento_valido()
    )

    assert documento.id_evento == 1
    assert documento.resultado == "ok"
    assert isinstance(documento.fecha_hora_utc, datetime)
    assert documento.fecha_hora_utc.utcoffset() is not None


def test_rechazar_fecha_sin_zona_horaria() -> None:
    datos = evento_valido()
    datos["fecha_hora_utc"] = "2026-11-01T00:00:00"

    with pytest.raises(ValidationError):
        EventoConsultaDocumento.model_validate(datos)
