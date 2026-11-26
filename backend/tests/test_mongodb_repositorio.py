
"""Pruebas del repositorio MongoDB sin conexion real."""

from unittest.mock import MagicMock

import pytest

from cafeterias_api.repositories.mongodb import (
    RepositorioEventosMongo,
)

URI_PRUEBA = "mongodb://localhost:27018"


def preparar_cliente(
    monkeypatch: pytest.MonkeyPatch,
) -> MagicMock:
    cliente = MagicMock()

    monkeypatch.setattr(
        "cafeterias_api.repositories.mongodb.MongoClient",
        lambda *args, **kwargs: cliente,
    )

    return cliente


def test_uri_vacia_es_rechazada() -> None:
    with pytest.raises(ValueError, match="obligatoria"):
        RepositorioEventosMongo("")


def test_verificar_conexion(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    cliente = preparar_cliente(monkeypatch)

    repositorio = RepositorioEventosMongo(URI_PRUEBA)
    repositorio.verificar_conexion()

    cliente.admin.command.assert_called_once_with("ping")


def test_crear_indices(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    cliente = preparar_cliente(monkeypatch)

    repositorio = RepositorioEventosMongo(URI_PRUEBA)
    repositorio.crear_indices()

    base = cliente.__getitem__.return_value
    coleccion = base.__getitem__.return_value

    cliente.__getitem__.assert_called_once_with(
        "cafeterias_uaa_analitica"
    )

    base.__getitem__.assert_called_once_with(
        "eventos_consulta"
    )

    assert coleccion.create_index.call_count == 2

    indice_unico = (
        coleccion.create_index.call_args_list[0]
    )

    assert indice_unico.kwargs["unique"] is True
    assert indice_unico.kwargs["name"] == "id_evento_unico"

    repositorio.cerrar()
    cliente.close.assert_called_once()
