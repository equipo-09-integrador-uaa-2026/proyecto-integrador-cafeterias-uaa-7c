
from cafeterias_api.domain.models import Cafeteria, Campus, Establecimiento
from cafeterias_api.repositories.organizacion import RepositorioOrganizacion


class ServicioOrganizacion:
    def __init__(self, repositorio: RepositorioOrganizacion) -> None:
        self._repositorio = repositorio

    def listar_campus(self) -> list[Campus]:
        return self._repositorio.listar_campus()

    def listar_cafeterias(
        self,
        id_campus: int | None = None,
    ) -> list[Cafeteria]:
        return [
            cafeteria
            for cafeteria in self._repositorio.listar_cafeterias()
            if id_campus is None or cafeteria.id_campus == id_campus
        ]

    def listar_establecimientos(
        self,
        id_campus: int | None = None,
        id_cafeteria: int | None = None,
    ) -> list[Establecimiento]:
        return [
            establecimiento
            for establecimiento in self._repositorio.listar_establecimientos()
            if (id_campus is None or establecimiento.id_campus == id_campus)
            and (
                id_cafeteria is None
                or establecimiento.id_cafeteria == id_cafeteria
            )
        ]
