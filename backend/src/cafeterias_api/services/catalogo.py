
from cafeterias_api.domain.excepciones import (
    AlimentoNoDisponible,
    ProductoNoEncontrado,
)
from cafeterias_api.domain.models import Alimento
from cafeterias_api.repositories.alimentos import RepositorioAlimentos


class ServicioCatalogo:
    def __init__(self, repositorio: RepositorioAlimentos) -> None:
        self._repositorio = repositorio

    def listar_productos(
        self,
        id_campus: int | None = None,
        id_establecimiento: int | None = None,
    ) -> list[Alimento]:
        return [
            alimento
            for alimento in self._repositorio.listar()
            if (id_campus is None or alimento.id_campus == id_campus)
            and (
                id_establecimiento is None
                or alimento.id_establecimiento == id_establecimiento
            )
        ]

    def obtener_producto(
        self,
        id_campus: int,
        id_establecimiento: int,
        id_producto: int,
    ) -> Alimento:
        alimento = self._repositorio.obtener(
            id_campus, id_establecimiento, id_producto
        )

        if alimento is None:
            raise ProductoNoEncontrado("Producto no encontrado")

        return alimento

    def validar_disponibilidad_para_pedido(
        self,
        id_campus: int,
        id_establecimiento: int,
        id_producto: int,
    ) -> Alimento:
        alimento = self.obtener_producto(
            id_campus, id_establecimiento, id_producto
        )

        if not alimento.disponible:
            raise AlimentoNoDisponible("Producto no disponible")

        return alimento
