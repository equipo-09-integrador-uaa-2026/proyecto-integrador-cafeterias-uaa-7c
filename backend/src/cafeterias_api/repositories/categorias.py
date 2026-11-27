
"""Repositorios de categorias del catalogo."""

from collections.abc import Iterable
from typing import Protocol

import psycopg
from psycopg.rows import dict_row

from cafeterias_api.domain.categorias import Categoria


class RepositorioCategorias(Protocol):
    def listar(self) -> list[Categoria]: ...


class RepositorioCategoriasEnMemoria:
    def __init__(
        self,
        categorias: Iterable[Categoria],
    ) -> None:
        self._categorias = list(categorias)

    def listar(self) -> list[Categoria]:
        return list(self._categorias)


class RepositorioCategoriasPostgres:
    def __init__(self, dsn: str) -> None:
        self._dsn = dsn

    def listar(self) -> list[Categoria]:
        consulta = """
            SELECT id_categoria, nombre
            FROM categoria
            ORDER BY nombre, id_categoria
        """

        with (
            psycopg.connect(
                self._dsn,
                row_factory=dict_row,
            ) as conexion,
            conexion.cursor() as cursor,
        ):
            cursor.execute(consulta)
            filas = cursor.fetchall()

        return [
            Categoria(
                id_categoria=fila["id_categoria"],
                nombre=fila["nombre"],
            )
            for fila in filas
        ]
