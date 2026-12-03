
"""Validaciones complementarias de documentos MongoDB."""

from unittest.mock import MagicMock

import pytest
from pydantic import ValidationError

from cafeterias_api.repositories.mongodb import RepositorioEventosMongo


def evento_valido(id_evento=1):
    """Generar exclusivamente un evento sintetico."""

    return {
        "id_evento": id_evento,
        "fecha_hora_utc": "2026-11-01T00:00:00Z",
        "id_campus": 1,
        "id_establecimiento": 10,
        "id_producto": 1,
        "tipo_evento": "consulta_menu",
        "duracion_ms": 150,
        "resultado": "ok",
    }


@pytest.fixture
def entorno(monkeypatch):
    cliente = MagicMock()

    monkeypatch.setattr(
        "cafeterias_api.repositories.mongodb.MongoClient",
        lambda *args, **kwargs: cliente,
    )

    repositorio = RepositorioEventosMongo(
        "mongodb://127.0.0.1:27018"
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
        {"id_campus": {"$gt": 0}},
        {"id_establecimiento": {"$ne": None}},
        {"id_producto": {"$in": [1, 2]}},
        {"duracion_ms": {"$gt": 100}},
        {"tipo_evento": {"$regex": ".*"}},
        {"tipo_evento": "evento_no_autorizado"},
        {"id_evento": True},
        {"id_evento": "2"},
    ],
    ids=[
        "operador-campus",
        "operador-establecimiento",
        "operador-producto",
        "operador-duracion",
        "operador-tipo-evento",
        "tipo-evento-no-permitido",
        "identificador-booleano",
        "identificador-texto",
    ],
)
def test_rechazar_lote_con_documento_invalido(
    entorno,
    cambios,
):
    repositorio, coleccion = entorno

    documento_invalido = {
        **evento_valido(2),
        **cambios,
    }

    documentos = [
        evento_valido(1),
        documento_invalido,
        evento_valido(3),
    ]

    with pytest.raises(ValidationError):
        repositorio.guardar_lote(documentos)

    # Ninguno de los documentos del lote debe escribirse.
    coleccion.bulk_write.assert_not_called()
