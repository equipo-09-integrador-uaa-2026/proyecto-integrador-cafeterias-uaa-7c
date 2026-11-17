
from decimal import Decimal

import pytest

from cafeterias_api.domain.models import Alimento
from cafeterias_api.schemas.productos import convertir_producto


def crear_alimento(precio: Decimal) -> Alimento:
    return Alimento(
        id_producto=1,
        id_establecimiento=10,
        id_campus=1,
        nombre="Producto de prueba",
        precio=precio,
    )


@pytest.mark.parametrize("precio", ["0.00", "45.00"])
def test_acepta_precios_validos(precio: str) -> None:
    alimento = crear_alimento(Decimal(precio))

    assert alimento.precio == Decimal(precio)


@pytest.mark.parametrize(
    "precio",
    ["-0.01", "NaN", "Infinity", "45.001"],
)
def test_rechaza_precios_invalidos(precio: str) -> None:
    with pytest.raises(ValueError, match="precio"):
        crear_alimento(Decimal(precio))


def test_rechaza_precio_float() -> None:
    with pytest.raises(TypeError, match="precio"):
        Alimento(
            id_producto=1,
            id_establecimiento=10,
            id_campus=1,
            nombre="Producto incorrecto",
            precio=45.0,  # type: ignore[arg-type]
        )


@pytest.mark.parametrize("cantidad", [True, 1.5])
def test_rechaza_cantidad_no_entera(cantidad: object) -> None:
    alimento = crear_alimento(Decimal("20.00"))

    with pytest.raises(ValueError, match="cantidad"):
        alimento.calcular_subtotal(cantidad)  # type: ignore[arg-type]


def test_precio_se_convierte_a_centavos() -> None:
    alimento = crear_alimento(Decimal("45.00"))

    respuesta = convertir_producto(alimento)

    assert respuesta.precio_centavos == 4500
