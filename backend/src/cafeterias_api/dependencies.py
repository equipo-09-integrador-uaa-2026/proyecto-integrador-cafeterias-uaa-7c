
from decimal import Decimal

from cafeterias_api.domain.models import Alimento, Cafeteria, Campus, Establecimiento
from cafeterias_api.repositories.alimentos import RepositorioAlimentosEnMemoria
from cafeterias_api.repositories.organizacion import RepositorioOrganizacionEnMemoria
from cafeterias_api.services.catalogo import ServicioCatalogo
from cafeterias_api.services.organizacion import ServicioOrganizacion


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



def crear_servicio_organizacion() -> ServicioOrganizacion:
    campus_demo = [
        Campus(1, "Campus de demostracion 1"),
        Campus(2, "Campus de demostracion 2"),
    ]

    cafeterias_demo = [
        Cafeteria(100, 1, "Cafeteria demo norte"),
        Cafeteria(200, 2, "Cafeteria demo sur"),
    ]

    establecimientos_demo = [
        Establecimiento(10, 100, 1, "Loncheria demo"),
        Establecimiento(20, 200, 2, "Comida saludable demo"),
    ]

    repositorio = RepositorioOrganizacionEnMemoria(
        campus=campus_demo,
        cafeterias=cafeterias_demo,
        establecimientos=establecimientos_demo,
    )

    return ServicioOrganizacion(repositorio)
