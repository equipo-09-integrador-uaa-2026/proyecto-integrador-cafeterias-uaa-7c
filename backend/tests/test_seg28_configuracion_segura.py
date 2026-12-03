
"""Pruebas de configuracion segura del backend."""

import pytest

from cafeterias_api import dependencies


@pytest.mark.parametrize(
    "crear_servicio",
    [
        dependencies.crear_servicio_catalogo,
        dependencies.crear_servicio_organizacion,
        dependencies.crear_servicio_categorias,
    ],
)
def test_postgres_requiere_dsn(
    monkeypatch,
    crear_servicio,
):
    monkeypatch.setenv(
        "CATALOGO_DATA_SOURCE",
        "postgres",
    )

    monkeypatch.delenv(
        "DATABASE_URL",
        raising=False,
    )

    with pytest.raises(
        RuntimeError,
        match="DATABASE_URL",
    ):
        crear_servicio()


@pytest.mark.parametrize(
    "crear_servicio",
    [
        dependencies.crear_servicio_catalogo,
        dependencies.crear_servicio_organizacion,
        dependencies.crear_servicio_categorias,
    ],
)
def test_postgres_rechaza_dsn_inconsistente(
    monkeypatch,
    crear_servicio,
):
    monkeypatch.setattr(
        dependencies,
        "_origen_datos",
        lambda: ("postgres", None),
    )

    with pytest.raises(
        RuntimeError,
        match="DATABASE_URL",
    ):
        crear_servicio()
