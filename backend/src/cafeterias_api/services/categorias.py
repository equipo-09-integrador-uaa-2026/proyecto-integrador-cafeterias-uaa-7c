
"""Servicio de consulta de categorias."""

from cafeterias_api.domain.categorias import Categoria
from cafeterias_api.repositories.categorias import (
    RepositorioCategorias,
)


class ServicioCategorias:
    def __init__(
        self,
        repositorio: RepositorioCategorias,
    ) -> None:
        self._repositorio = repositorio

    def listar(self) -> list[Categoria]:
        return self._repositorio.listar()
