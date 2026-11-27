
"""Pruebas del endpoint de categorias."""

from unittest.mock import MagicMock
from uuid import UUID

from fastapi.testclient import TestClient

from cafeterias_api.main import app
from cafeterias_api.repositories.categorias import (
    RepositorioCategoriasPostgres,
)


def test_listar_categorias_demo() -> None:
    respuesta = TestClient(app).get("/api/v1/categorias")

    assert respuesta.status_code == 200
    assert len(respuesta.json()) == 1
    assert respuesta.json()[0]["nombre"] == "Categoria DEMO"


def test_categoria_tiene_uuid() -> None:
    respuesta = TestClient(app).get("/api/v1/categorias")

    identificador = respuesta.json()[0]["id_categoria"]

    assert isinstance(UUID(identificador), UUID)


def test_categorias_en_openapi() -> None:
    respuesta = TestClient(app).get("/openapi.json")

    assert respuesta.status_code == 200
    assert "/api/v1/categorias" in respuesta.json()["paths"]


def test_repositorio_postgresql(
    monkeypatch,
) -> None:
    conexion = MagicMock()
    cursor = MagicMock()

    conexion.__enter__.return_value = conexion
    conexion.cursor.return_value.__enter__.return_value = cursor

    categoria_id = UUID(
        "40000000-0000-4000-8000-000000000101"
    )

    cursor.fetchall.return_value = [
        {
            "id_categoria": categoria_id,
            "nombre": "Bebidas",
        }
    ]

    monkeypatch.setattr(
        "cafeterias_api.repositories.categorias.psycopg.connect",
        lambda *args, **kwargs: conexion,
    )

    repositorio = RepositorioCategoriasPostgres(
        "postgresql://prueba.invalid/db"
    )

    categorias = repositorio.listar()

    assert len(categorias) == 1
    assert categorias[0].id_categoria == categoria_id
    assert categorias[0].nombre == "Bebidas"

    consulta = cursor.execute.call_args.args[0]

    assert "FROM categoria" in consulta
