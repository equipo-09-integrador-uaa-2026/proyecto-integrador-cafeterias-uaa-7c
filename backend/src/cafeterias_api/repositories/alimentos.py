from collections.abc import Iterable
from typing import Protocol
from uuid import UUID

from cafeterias_api.domain.models import Alimento


class RepositorioAlimentos(Protocol):
    def listar(self) -> list[Alimento]: ...

    def obtener(
        self, id_campus: int, id_establecimiento: int | UUID, id_producto: int | UUID
    ) -> Alimento | None: ...


class RepositorioAlimentosEnMemoria:
    def __init__(self, alimentos: Iterable[Alimento]) -> None:
        self._alimentos = list(alimentos)

    def listar(self) -> list[Alimento]:
        return list(self._alimentos)

    def obtener(
        self, id_campus: int, id_establecimiento: int | UUID, id_producto: int | UUID
    ) -> Alimento | None:
        for alimento in self._alimentos:
            if (
                alimento.id_campus == id_campus
                and alimento.id_establecimiento == id_establecimiento
                and alimento.id_producto == id_producto
            ):
                return alimento
        return None
