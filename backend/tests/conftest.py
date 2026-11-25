
"""Configuracion comun para pruebas automatizadas."""

import pytest


@pytest.fixture(autouse=True)
def configurar_catalogo_demo(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    """Aislar las pruebas del PostgreSQL local por defecto."""

    monkeypatch.setenv("CATALOGO_DATA_SOURCE", "demo")
