
"""Pruebas de reglas de negocio y permisos de administracion."""

from decimal import Decimal
from unittest.mock import MagicMock
from uuid import UUID

import pytest

from cafeterias_api.domain.excepciones import (
    PermisoDenegado,
    ProductoNoEncontrado,
)
from cafeterias_api.schemas.administracion import (
    MenuActualizarSolicitud,
    ProductoCrearSolicitud,
    ProductoEditarSolicitud,
)
from cafeterias_api.services.administracion import (
    ServicioAdministracionCatalogo,
)

USUARIO = UUID("30000000-0000-4000-8000-000000000101")
ESTABLECIMIENTO = UUID("20000000-0000-4000-8000-000000000101")
CATEGORIA = UUID("40000000-0000-4000-8000-000000000101")
PRODUCTO = UUID("50000000-0000-4000-8000-000000000101")


def preparar_servicio(
    autorizado: bool = True,
) -> tuple[ServicioAdministracionCatalogo, MagicMock, MagicMock]:
    repositorio = MagicMock()
    permisos = MagicMock()

    permisos.puede_administrar.return_value = autorizado
    repositorio.crear_producto.return_value = PRODUCTO
    repositorio.actualizar_menu.return_value = True

    servicio = ServicioAdministracionCatalogo(
        repositorio,
        permisos,
    )
    return servicio, repositorio, permisos


def solicitud_producto() -> ProductoCrearSolicitud:
    return ProductoCrearSolicitud(
        id_establecimiento=ESTABLECIMIENTO,
        id_categoria=CATEGORIA,
        nombre="Molletes DEMO",
        descripcion="Producto sintetico",
        ingredientes=["Pan", "Frijoles"],
        alergenos="Leche",
        precio_centavos=3550,
        disponible=True,
    )


def test_responsable_autorizado_crea_producto() -> None:
    servicio, repositorio, permisos = preparar_servicio()

    resultado = servicio.registrar_producto(
        id_usuario=USUARIO,
        solicitud=solicitud_producto(),
    )

    assert resultado == PRODUCTO

    permisos.puede_administrar.assert_called_once_with(
        USUARIO,
        ESTABLECIMIENTO,
    )

    repositorio.crear_producto.assert_called_once_with(
        id_establecimiento=ESTABLECIMIENTO,
        id_categoria=CATEGORIA,
        nombre="Molletes DEMO",
        descripcion="Producto sintetico",
        ingredientes=("Pan", "Frijoles"),
        alergenos="Leche",
        imagen_url=None,
        precio=Decimal("35.50"),
        disponible=True,
    )


def test_usuario_no_autorizado_no_crea_producto() -> None:
    servicio, repositorio, _ = preparar_servicio(
        autorizado=False
    )

    with pytest.raises(PermisoDenegado, match="permiso"):
        servicio.registrar_producto(
            id_usuario=USUARIO,
            solicitud=solicitud_producto(),
        )

    repositorio.crear_producto.assert_not_called()


def test_responsable_actualiza_precio() -> None:
    servicio, repositorio, _ = preparar_servicio()

    servicio.modificar_menu(
        id_usuario=USUARIO,
        id_establecimiento=ESTABLECIMIENTO,
        id_producto=PRODUCTO,
        solicitud=MenuActualizarSolicitud(
            precio_centavos=4200
        ),
    )

    repositorio.actualizar_menu.assert_called_once_with(
        id_establecimiento=ESTABLECIMIENTO,
        id_producto=PRODUCTO,
        precio=Decimal(42),
        disponible=None,
    )


def test_responsable_desactiva_producto() -> None:
    servicio, repositorio, _ = preparar_servicio()

    servicio.modificar_menu(
        id_usuario=USUARIO,
        id_establecimiento=ESTABLECIMIENTO,
        id_producto=PRODUCTO,
        solicitud=MenuActualizarSolicitud(
            disponible=False
        ),
    )

    repositorio.actualizar_menu.assert_called_once_with(
        id_establecimiento=ESTABLECIMIENTO,
        id_producto=PRODUCTO,
        precio=None,
        disponible=False,
    )


def test_precio_cero_es_una_actualizacion_valida() -> None:
    servicio, repositorio, _ = preparar_servicio()

    servicio.modificar_menu(
        id_usuario=USUARIO,
        id_establecimiento=ESTABLECIMIENTO,
        id_producto=PRODUCTO,
        solicitud=MenuActualizarSolicitud(
            precio_centavos=0
        ),
    )

    assert (
        repositorio.actualizar_menu.call_args.kwargs["precio"]
        == Decimal(0)
    )


def test_usuario_no_autorizado_no_actualiza_menu() -> None:
    servicio, repositorio, _ = preparar_servicio(
        autorizado=False
    )

    with pytest.raises(PermisoDenegado):
        servicio.modificar_menu(
            id_usuario=USUARIO,
            id_establecimiento=ESTABLECIMIENTO,
            id_producto=PRODUCTO,
            solicitud=MenuActualizarSolicitud(
                disponible=False
            ),
        )

    repositorio.actualizar_menu.assert_not_called()


def test_menu_inexistente_genera_error() -> None:
    servicio, repositorio, _ = preparar_servicio()

    repositorio.actualizar_menu.return_value = False

    with pytest.raises(
        ProductoNoEncontrado,
        match="Producto no encontrado",
    ):
        servicio.modificar_menu(
            id_usuario=USUARIO,
            id_establecimiento=ESTABLECIMIENTO,
            id_producto=PRODUCTO,
            solicitud=MenuActualizarSolicitud(
                disponible=True
            ),
        )


def solicitud_edicion() -> ProductoEditarSolicitud:
    return ProductoEditarSolicitud(
        id_categoria=CATEGORIA,
        nombre="Molletes editados",
        descripcion="Descripcion actualizada",
        ingredientes=["Pan", "Queso"],
        alergenos="Leche",
        imagen_url=None,
    )


def test_responsable_autorizado_edita_producto() -> None:
    servicio, repositorio, permisos = preparar_servicio()
    repositorio.actualizar_producto.return_value = True

    servicio.editar_producto(
        id_usuario=USUARIO,
        id_establecimiento=ESTABLECIMIENTO,
        id_producto=PRODUCTO,
        solicitud=solicitud_edicion(),
    )

    permisos.puede_administrar.assert_called_once_with(
        USUARIO,
        ESTABLECIMIENTO,
    )

    repositorio.actualizar_producto.assert_called_once_with(
        id_establecimiento=ESTABLECIMIENTO,
        id_producto=PRODUCTO,
        id_categoria=CATEGORIA,
        nombre="Molletes editados",
        descripcion="Descripcion actualizada",
        ingredientes=("Pan", "Queso"),
        alergenos="Leche",
        imagen_url=None,
    )


def test_usuario_no_autorizado_no_edita_producto() -> None:
    servicio, repositorio, _ = preparar_servicio(
        autorizado=False
    )

    with pytest.raises(PermisoDenegado):
        servicio.editar_producto(
            id_usuario=USUARIO,
            id_establecimiento=ESTABLECIMIENTO,
            id_producto=PRODUCTO,
            solicitud=solicitud_edicion(),
        )

    repositorio.actualizar_producto.assert_not_called()


def test_edicion_de_producto_inexistente() -> None:
    servicio, repositorio, _ = preparar_servicio()

    repositorio.actualizar_producto.return_value = False

    with pytest.raises(ProductoNoEncontrado):
        servicio.editar_producto(
            id_usuario=USUARIO,
            id_establecimiento=ESTABLECIMIENTO,
            id_producto=PRODUCTO,
            solicitud=solicitud_edicion(),
        )
