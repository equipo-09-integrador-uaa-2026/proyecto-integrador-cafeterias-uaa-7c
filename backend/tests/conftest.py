
"""Configuracion comun para pruebas automatizadas."""

import pytest

from cafeterias_api.security import limite_autenticacion


@pytest.fixture(autouse=True)
def configurar_catalogo_demo(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    """Aislar las pruebas del PostgreSQL local por defecto."""

    monkeypatch.setenv("CATALOGO_DATA_SOURCE", "demo")

@pytest.fixture(autouse=True)
def aislar_limitador_login(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    """Evitar compartir intentos entre pruebas independientes."""

    monkeypatch.setattr(
        limite_autenticacion,
        "limitador_login",
        limite_autenticacion.LimitadorAutenticacion(),
    )