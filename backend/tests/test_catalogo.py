import pytest

from cafeterias_api.dependencies import crear_servicio_catalogo
from cafeterias_api.domain.excepciones import ProductoNoEncontrado


def test_catalogo_tiene_tres_productos_demo() -> None:
    servicio = crear_servicio_catalogo()

    assert len(servicio.listar_productos()) == 3


def test_filtrar_por_campus() -> None:
    servicio = crear_servicio_catalogo()

    resultado = servicio.listar_productos(id_campus=1)

    assert len(resultado) == 2
    assert all(item.id_campus == 1 for item in resultado)


def test_filtrar_por_establecimiento() -> None:
    servicio = crear_servicio_catalogo()

    resultado = servicio.listar_productos(id_establecimiento=20)

    assert len(resultado) == 1
    assert resultado[0].nombre == "Ensalada de prueba"


def test_no_mezclar_campus_y_establecimiento() -> None:
    servicio = crear_servicio_catalogo()

    resultado = servicio.listar_productos(
        id_campus=1,
        id_establecimiento=20,
    )

    assert resultado == []


def test_obtener_producto_por_clave_compuesta() -> None:
    servicio = crear_servicio_catalogo()

    producto = servicio.obtener_producto(2, 20, 1)

    assert producto is not None
    assert producto.nombre == "Ensalada de prueba"



def test_producto_no_encontrado_en_otro_campus() -> None:
    servicio = crear_servicio_catalogo()

    with pytest.raises(ProductoNoEncontrado):
        servicio.obtener_producto(1, 20, 1)
