
from decimal import Decimal

from cafeterias_api.domain.models import Alimento
from cafeterias_api.repositories.alimentos import RepositorioAlimentosEnMemoria
from cafeterias_api.services.catalogo import ServicioCatalogo


def crear_servicio_catalogo() -> ServicioCatalogo:
    productos_demo = [
        Alimento(
            1, 10, 1, "Sandwich de prueba", Decimal("45.00")
        ),
        Alimento(
            2, 10, 1, "Agua de prueba", Decimal("18.00")
        ),
        Alimento(
            1, 20, 2, "Ensalada de prueba", Decimal("55.00")
        ),
    ]

    repositorio = RepositorioAlimentosEnMemoria(productos_demo)

    return ServicioCatalogo(repositorio)
