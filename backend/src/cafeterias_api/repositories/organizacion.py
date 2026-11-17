
from collections.abc import Iterable
from typing import Protocol

from cafeterias_api.domain.models import Cafeteria, Campus, Establecimiento


class RepositorioOrganizacion(Protocol):
    def listar_campus(self) -> list[Campus]: ...

    def listar_cafeterias(self) -> list[Cafeteria]: ...

    def listar_establecimientos(self) -> list[Establecimiento]: ...


class RepositorioOrganizacionEnMemoria:
    def __init__(
        self,
        campus: Iterable[Campus],
        cafeterias: Iterable[Cafeteria],
        establecimientos: Iterable[Establecimiento],
    ) -> None:
        self._campus = list(campus)
        self._cafeterias = list(cafeterias)
        self._establecimientos = list(establecimientos)

    def listar_campus(self) -> list[Campus]:
        return list(self._campus)

    def listar_cafeterias(self) -> list[Cafeteria]:
        return list(self._cafeterias)

    def listar_establecimientos(self) -> list[Establecimiento]:
        return list(self._establecimientos)
