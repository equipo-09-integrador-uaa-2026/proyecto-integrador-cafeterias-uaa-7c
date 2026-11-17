
from decimal import Decimal

import pytest

from cafeterias_api.domain.models import (
    Alimento,
    Cafeteria,
    Campus,
    Establecimiento,
)


@pytest.fixture
def alimento_demo() -> Alimento:
    return Alimento(
        id_producto=1,
        id_establecimiento=10,
        id_campus=1,
        nombre="Sandwich",
        precio=Decimal("45.00"),
        ingredientes=("pan", "queso"),
    )


def test_jerarquia_de_catalogo() -> None:
    campus = Campus(1, "Campus de prueba")
    cafeteria = Cafeteria(5, campus.id_campus, "Cafeteria demo")
    establecimiento = Establecimiento(
        10, cafeteria.id_cafeteria, campus.id_campus, "Loncheria demo"
    )

    assert cafeteria.id_campus == campus.id_campus
    assert establecimiento.id_cafeteria == cafeteria.id_cafeteria
    assert establecimiento.id_campus == campus.id_campus


def test_alimento_calcula_subtotal(alimento_demo: Alimento) -> None:
    resultado = alimento_demo.calcular_subtotal(3)

    assert resultado == Decimal("135.00")


def test_precio_negativo_no_permitido() -> None:
    with pytest.raises(ValueError, match="precio"):
        Alimento(
            id_producto=2,
            id_establecimiento=10,
            id_campus=1,
            nombre="Producto incorrecto",
            precio=Decimal("-5.00"),
        )


@pytest.mark.parametrize("cantidad", [0, -2])
def test_cantidad_invalida(
    alimento_demo: Alimento, cantidad: int
) -> None:
    with pytest.raises(ValueError, match="cantidad"):
        alimento_demo.calcular_subtotal(cantidad)


def test_disponibilidad_manual(alimento_demo: Alimento) -> None:
    assert alimento_demo.disponible is True

    alimento_demo.disponible = False

    assert alimento_demo.disponible is False
