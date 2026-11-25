
"""Pruebas de validacion para administrar productos y menus."""

from decimal import Decimal

import pytest
from pydantic import ValidationError

from cafeterias_api.schemas.administracion import (
    MenuActualizarSolicitud,
    ProductoCrearSolicitud,
    ProductoEditarSolicitud,
)

DATOS_VALIDOS = {
    "id_establecimiento": "20000000-0000-4000-8000-000000000101",
    "id_categoria": "40000000-0000-4000-8000-000000000101",
    "nombre": "  Molletes DEMO  ",
    "descripcion": "Producto sintetico",
    "ingredientes": [" Pan ", "Frijoles", "Queso"],
    "alergenos": "Leche",
    "precio_centavos": 3550,
    "disponible": True,
}


def test_crear_producto_valido() -> None:
    solicitud = ProductoCrearSolicitud.model_validate(DATOS_VALIDOS)

    assert solicitud.nombre == "Molletes DEMO"
    assert solicitud.ingredientes == ["Pan", "Frijoles", "Queso"]
    assert solicitud.precio_centavos == 3550
    assert solicitud.precio_en_pesos() == Decimal("35.50")


@pytest.mark.parametrize("nombre", ["", "   "])
def test_rechazar_nombre_vacio(nombre: str) -> None:
    datos = {**DATOS_VALIDOS, "nombre": nombre}

    with pytest.raises(ValidationError):
        ProductoCrearSolicitud.model_validate(datos)


@pytest.mark.parametrize(
    "precio",
    [-1, 12.5, "3550", True, 10_000_000_000],
)
def test_rechazar_precio_invalido(precio: object) -> None:
    datos = {**DATOS_VALIDOS, "precio_centavos": precio}

    with pytest.raises(ValidationError):
        ProductoCrearSolicitud.model_validate(datos)


@pytest.mark.parametrize(
    "ingredientes",
    [["Pan", " "], ["Frijoles, Queso"]],
)
def test_rechazar_ingredientes_invalidos(
    ingredientes: list[str],
) -> None:
    datos = {**DATOS_VALIDOS, "ingredientes": ingredientes}

    with pytest.raises(ValidationError):
        ProductoCrearSolicitud.model_validate(datos)


def test_rechazar_campos_desconocidos() -> None:
    datos = {**DATOS_VALIDOS, "usuario_id": 123}

    with pytest.raises(ValidationError):
        ProductoCrearSolicitud.model_validate(datos)


def test_actualizar_disponibilidad() -> None:
    solicitud = MenuActualizarSolicitud(disponible=False)

    assert solicitud.disponible is False
    assert solicitud.precio_centavos is None


def test_actualizar_precio() -> None:
    solicitud = MenuActualizarSolicitud(precio_centavos=4200)

    assert solicitud.precio_centavos == 4200


def test_rechazar_actualizacion_vacia() -> None:
    with pytest.raises(ValidationError):
        MenuActualizarSolicitud()


def test_rechazar_precio_negativo_en_menu() -> None:
    with pytest.raises(ValidationError):
        MenuActualizarSolicitud(precio_centavos=-100)


def datos_para_editar() -> dict:
    return {
        "id_categoria": DATOS_VALIDOS["id_categoria"],
        "nombre": "  Molletes editados  ",
        "descripcion": "Nueva descripcion",
        "ingredientes": [" Pan ", "Queso"],
        "alergenos": "Leche",
        "imagen_url": None,
    }


def test_edicion_de_producto_valida() -> None:
    solicitud = ProductoEditarSolicitud.model_validate(
        datos_para_editar()
    )

    assert solicitud.nombre == "Molletes editados"
    assert solicitud.ingredientes == ["Pan", "Queso"]


def test_edicion_rechaza_nombre_vacio() -> None:
    datos = {**datos_para_editar(), "nombre": "   "}

    with pytest.raises(ValidationError):
        ProductoEditarSolicitud.model_validate(datos)


def test_edicion_no_acepta_precio_en_datos_generales() -> None:
    datos = {
        **datos_para_editar(),
        "precio_centavos": 5000,
    }

    with pytest.raises(ValidationError):
        ProductoEditarSolicitud.model_validate(datos)
