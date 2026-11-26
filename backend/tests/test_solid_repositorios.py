
"""Prueba de sustitucion de repositorios mediante contratos."""

from decimal import Decimal
from uuid import UUID

from cafeterias_api.domain.models import Alimento
from cafeterias_api.repositories.alimentos import (
    RepositorioAlimentosEnMemoria,
)
from cafeterias_api.services.catalogo import ServicioCatalogo

PRODUCTO = UUID("50000000-0000-4000-8000-000000000101")
ESTABLECIMIENTO = UUID("20000000-0000-4000-8000-000000000101")


def alimento_demo() -> Alimento:
    return Alimento(
        id_producto=PRODUCTO,
        id_establecimiento=ESTABLECIMIENTO,
        id_campus=1,
        nombre="Molletes DEMO",
        precio=Decimal("35.50"),
    )


class RepositorioFalso:
    """Implementa el contrato sin usar base de datos."""

    def __init__(self, alimento: Alimento) -> None:
        self._alimento = alimento

    def listar(self) -> list[Alimento]:
        return [self._alimento]

    def obtener(
        self,
        id_campus: int,
        id_establecimiento: int | UUID,
        id_producto: int | UUID,
    ) -> Alimento | None:
        if (
            id_campus == self._alimento.id_campus
            and id_establecimiento
            == self._alimento.id_establecimiento
            and id_producto == self._alimento.id_producto
        ):
            return self._alimento

        return None


def test_servicio_funciona_con_repositorios_intercambiables() -> None:
    alimento = alimento_demo()

    repositorios = [
        RepositorioAlimentosEnMemoria([alimento]),
        RepositorioFalso(alimento),
    ]

    for repositorio in repositorios:
        servicio = ServicioCatalogo(repositorio)

        productos = servicio.listar_productos(
            id_campus=1,
            id_establecimiento=ESTABLECIMIENTO,
        )

        producto = servicio.obtener_producto(
            id_campus=1,
            id_establecimiento=ESTABLECIMIENTO,
            id_producto=PRODUCTO,
        )

        assert len(productos) == 1
        assert producto.nombre == "Molletes DEMO"
        assert producto.precio == Decimal("35.50")
