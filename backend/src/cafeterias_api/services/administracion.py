
"""Servicio de negocio para administrar productos y menus."""

from decimal import Decimal
from typing import Protocol
from uuid import UUID

from cafeterias_api.domain.excepciones import (
    PermisoDenegado,
    ProductoNoEncontrado,
)
from cafeterias_api.schemas.administracion import (
    MenuActualizarSolicitud,
    ProductoCrearSolicitud,
    ProductoEditarSolicitud,
)


class PermisosAdministracion(Protocol):
    def puede_administrar(
        self,
        id_usuario: UUID,
        id_establecimiento: UUID,
    ) -> bool: ...


class EscrituraCatalogo(Protocol):
    def crear_producto(
        self,
        *,
        id_establecimiento: UUID,
        id_categoria: UUID,
        nombre: str,
        descripcion: str,
        ingredientes: tuple[str, ...],
        alergenos: str,
        imagen_url: str | None,
        precio: Decimal,
        disponible: bool,
    ) -> UUID: ...

    def actualizar_menu(
        self,
        *,
        id_establecimiento: UUID,
        id_producto: UUID,
        precio: Decimal | None = None,
        disponible: bool | None = None,
    ) -> bool: ...


    def actualizar_producto(
        self,
        *,
        id_establecimiento: UUID,
        id_producto: UUID,
        id_categoria: UUID,
        nombre: str,
        descripcion: str,
        ingredientes: tuple[str, ...],
        alergenos: str,
        imagen_url: str | None,
    ) -> bool: ...



class ServicioAdministracionCatalogo:
    """Aplica permisos y coordina escrituras del catalogo."""

    def __init__(
        self,
        repositorio: EscrituraCatalogo,
        permisos: PermisosAdministracion,
    ) -> None:
        self._repositorio = repositorio
        self._permisos = permisos

    def _verificar_permiso(
        self,
        id_usuario: UUID,
        id_establecimiento: UUID,
    ) -> None:
        if not self._permisos.puede_administrar(
            id_usuario,
            id_establecimiento,
        ):
            raise PermisoDenegado(
                "No tiene permiso para administrar este establecimiento"
            )

    def registrar_producto(
        self,
        *,
        id_usuario: UUID,
        solicitud: ProductoCrearSolicitud,
    ) -> UUID:
        """Autorizar y registrar un nuevo producto con su menu."""

        self._verificar_permiso(
            id_usuario,
            solicitud.id_establecimiento,
        )

        return self._repositorio.crear_producto(
            id_establecimiento=solicitud.id_establecimiento,
            id_categoria=solicitud.id_categoria,
            nombre=solicitud.nombre,
            descripcion=solicitud.descripcion,
            ingredientes=tuple(solicitud.ingredientes),
            alergenos=solicitud.alergenos,
            imagen_url=solicitud.imagen_url,
            precio=solicitud.precio_en_pesos(),
            disponible=solicitud.disponible,
        )

    def modificar_menu(
        self,
        *,
        id_usuario: UUID,
        id_establecimiento: UUID,
        id_producto: UUID,
        solicitud: MenuActualizarSolicitud,
    ) -> None:
        """Autorizar cambios de precio o disponibilidad."""

        self._verificar_permiso(
            id_usuario,
            id_establecimiento,
        )

        precio = None

        if solicitud.precio_centavos is not None:
            precio = (
                Decimal(solicitud.precio_centavos) / Decimal(100)
            )

        actualizado = self._repositorio.actualizar_menu(
            id_establecimiento=id_establecimiento,
            id_producto=id_producto,
            precio=precio,
            disponible=solicitud.disponible,
        )

        if not actualizado:
            raise ProductoNoEncontrado(
                "Producto no encontrado en el menu indicado"
            )


    def editar_producto(
        self,
        *,
        id_usuario: UUID,
        id_establecimiento: UUID,
        id_producto: UUID,
        solicitud: ProductoEditarSolicitud,
    ) -> None:
        """Autorizar y editar los datos generales de un producto."""

        self._verificar_permiso(
            id_usuario,
            id_establecimiento,
        )

        actualizado = self._repositorio.actualizar_producto(
            id_establecimiento=id_establecimiento,
            id_producto=id_producto,
            id_categoria=solicitud.id_categoria,
            nombre=solicitud.nombre,
            descripcion=solicitud.descripcion,
            ingredientes=tuple(solicitud.ingredientes),
            alergenos=solicitud.alergenos,
            imagen_url=solicitud.imagen_url,
        )

        if not actualizado:
            raise ProductoNoEncontrado(
                "Producto inexistente o no editable en este establecimiento"
            )