
from decimal import Decimal

import pytest
from fastapi.testclient import TestClient

from cafeterias_api.domain.excepciones import (
    AlimentoNoDisponible,
    ProductoNoEncontrado,
)
from cafeterias_api.domain.models import Alimento
from cafeterias_api.main import app
from cafeterias_api.repositories.alimentos import RepositorioAlimentosEnMemoria
from cafeterias_api.services.catalogo import ServicioCatalogo


@pytest.fixture
def servicio_demo() -> ServicioCatalogo:
    alimentos = [
        Alimento(
            1, 10, 1, "Sandwich", Decimal("45.00"), disponible=True
        ),
        Alimento(
            2, 10, 1, "Agua", Decimal("18.00"), disponible=False
        ),
    ]

    repositorio = RepositorioAlimentosEnMemoria(alimentos)
    return ServicioCatalogo(repositorio)


def test_producto_inexistente_lanza_excepcion(
    servicio_demo: ServicioCatalogo,
) -> None:
    with pytest.raises(ProductoNoEncontrado, match="Producto no encontrado"):
        servicio_demo.obtener_producto(1, 10, 99)


def test_producto_disponible_puede_validarse(
    servicio_demo: ServicioCatalogo,
) -> None:
    alimento = servicio_demo.validar_disponibilidad_para_pedido(1, 10, 1)

    assert alimento.nombre == "Sandwich"
    assert alimento.disponible is True


def test_producto_no_disponible_lanza_excepcion(
    servicio_demo: ServicioCatalogo,
) -> None:
    with pytest.raises(AlimentoNoDisponible, match="Producto no disponible"):
        servicio_demo.validar_disponibilidad_para_pedido(1, 10, 2)


def test_catalogo_muestra_productos_no_disponibles(
    servicio_demo: ServicioCatalogo,
) -> None:
    productos = servicio_demo.listar_productos()

    assert len(productos) == 2
    assert productos[1].disponible is False


def test_api_devuelve_error_404_sin_detalles_internos() -> None:
    cliente = TestClient(app)

    respuesta = cliente.get(
        "/api/v1/productos/99",
        params={"id_campus": 1, "id_establecimiento": 10},
    )

    assert respuesta.status_code == 404
    assert respuesta.json() == {"detail": "Producto no encontrado"}
