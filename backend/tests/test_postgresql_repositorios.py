"""Pruebas con conector simulado: no requieren servidor PostgreSQL activo."""

from decimal import Decimal
from uuid import UUID

import pytest

from cafeterias_api.dependencies import crear_servicio_catalogo, crear_servicio_organizacion
from cafeterias_api.repositories.postgresql import (
    RepositorioAlimentosPostgres,
    RepositorioOrganizacionPostgres,
)

CAFETERIA = UUID("10000000-0000-4000-8000-000000000001")
ESTABLECIMIENTO = UUID("20000000-0000-4000-8000-000000000001")
PRODUCTO = UUID("50000000-0000-4000-8000-000000000001")


class CursorFalso:
    def __init__(self, filas: list[dict], llamadas: list) -> None:
        self.filas = filas
        self.llamadas = llamadas

    def __enter__(self):
        return self

    def __exit__(self, *_):
        return False

    def execute(self, consulta, parametros=None):
        self.llamadas.append((consulta, parametros))

    def fetchall(self):
        return self.filas


class ConexionFalsa:
    def __init__(self, filas: list[dict], llamadas: list) -> None:
        self.filas = filas
        self.llamadas = llamadas

    def __enter__(self):
        return self

    def __exit__(self, *_):
        return False

    def cursor(self):
        return CursorFalso(self.filas, self.llamadas)


def simular_pg(monkeypatch, filas: list[dict]) -> list:
    llamadas: list = []

    def conectar(*args, **kwargs):
        assert args[0] == "postgresql://ejemplo.invalid/db"
        assert "row_factory" in kwargs
        return ConexionFalsa(filas, llamadas)

    monkeypatch.setattr("cafeterias_api.repositories.postgresql.psycopg.connect", conectar)
    return llamadas


def test_campus_desde_postgres(monkeypatch) -> None:
    llamadas = simular_pg(monkeypatch, [{"id_campus": 1, "nombre": "Campus Central"}])
    resultado = RepositorioOrganizacionPostgres("postgresql://ejemplo.invalid/db").listar_campus()
    assert resultado[0].nombre == "Campus Central"
    assert "FROM campus" in llamadas[0][0]


def test_cafeterias_y_establecimientos_con_uuid(monkeypatch) -> None:
    repo = RepositorioOrganizacionPostgres("postgresql://ejemplo.invalid/db")
    simular_pg(monkeypatch, [
        {"id_cafeteria": CAFETERIA, "id_campus": 1, "nombre": "Cafetería"}
    ])
    assert repo.listar_cafeterias()[0].id_cafeteria == CAFETERIA
    llamadas = simular_pg(monkeypatch, [{
        "id_establecimiento": ESTABLECIMIENTO,
        "id_cafeteria": CAFETERIA,
        "id_campus": 1,
        "nombre": "Negocio",
    }])
    assert repo.listar_establecimientos()[0].id_establecimiento == ESTABLECIMIENTO
    assert "JOIN cafeteria" in llamadas[0][0]


def test_menu_precio_disponibilidad_y_filtro_parametrizado(monkeypatch) -> None:
    fila = {
        "id_producto": PRODUCTO,
        "id_establecimiento": ESTABLECIMIENTO,
        "id_campus": 1,
        "nombre": "Alimento de prueba",
        "precio": Decimal("45.25"),
        "disponible": False,
        "ingredientes": "pan, queso",
        "descripcion": "Demostración",
        "alergenos": "leche",
        "imagen_url": None,
    }
    llamadas = simular_pg(monkeypatch, [fila])
    repo = RepositorioAlimentosPostgres("postgresql://ejemplo.invalid/db")
    alimento = repo.obtener(1, ESTABLECIMIENTO, PRODUCTO)
    assert alimento is not None
    assert alimento.precio == Decimal("45.25")
    assert alimento.ingredientes == ("pan", "queso")
    assert alimento.disponible is False
    assert llamadas[0][1] == (1, ESTABLECIMIENTO, PRODUCTO)
    assert "%s" in llamadas[0][0]
    assert repo.obtener(1, 10, 1) is None
    assert len(repo.listar()) == 1


def test_configuracion_selecciona_postgres(monkeypatch) -> None:
    monkeypatch.setenv("CATALOGO_DATA_SOURCE", "postgres")
    monkeypatch.setenv("DATABASE_URL", "postgresql://ejemplo.invalid/db")
    assert isinstance(crear_servicio_catalogo()._repositorio, RepositorioAlimentosPostgres)
    assert isinstance(
        crear_servicio_organizacion()._repositorio,
        RepositorioOrganizacionPostgres,
    )


def test_postgres_no_hace_fallback_si_falta_url(monkeypatch) -> None:
    monkeypatch.setenv("CATALOGO_DATA_SOURCE", "postgres")
    monkeypatch.delenv("DATABASE_URL", raising=False)
    with pytest.raises(RuntimeError, match="DATABASE_URL"):
        crear_servicio_catalogo()


def test_configuracion_rechaza_origen_desconocido(monkeypatch) -> None:
    monkeypatch.setenv("CATALOGO_DATA_SOURCE", "otra_fuente")
    with pytest.raises(ValueError, match="CATALOGO_DATA_SOURCE"):
        crear_servicio_organizacion()
