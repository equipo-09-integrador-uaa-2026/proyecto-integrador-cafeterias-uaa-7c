import os
from decimal import Decimal
from typing import Annotated
from uuid import UUID

from fastapi import Depends

from cafeterias_api.domain.categorias import Categoria
from cafeterias_api.domain.models import Alimento, Cafeteria, Campus, Establecimiento
from cafeterias_api.repositories.administracion import (
    RepositorioAdministracionPostgres,
)
from cafeterias_api.repositories.administracion_distribuida import (
    RepositorioEstadosPedidoDistribuido,
    RepositorioIndicadoresDistribuido,
    RepositorioPedidosGestorDistribuido,
)
from cafeterias_api.repositories.alimentos import RepositorioAlimentosEnMemoria
from cafeterias_api.repositories.analisis_catalogo import RepositorioPermisosAnalisisPostgres
from cafeterias_api.repositories.categorias import (
    RepositorioCategoriasEnMemoria,
    RepositorioCategoriasPostgres,
)
from cafeterias_api.repositories.conexiones_distribuidas import (
    modo_distribuido,
    obtener_dsn,
)
from cafeterias_api.repositories.credenciales import RepositorioCredencialesPostgres
from cafeterias_api.repositories.estados_pedido import (
    RepositorioEstadosPedidoPostgres,
)
from cafeterias_api.repositories.foros import (
    RepositorioForosPostgres,
)
from cafeterias_api.repositories.indicadores import (
    RepositorioIndicadoresPostgres,
)
from cafeterias_api.repositories.organizacion import RepositorioOrganizacionEnMemoria
from cafeterias_api.repositories.pedidos import (
    RepositorioPedidosDistribuido,
    RepositorioPedidosPostgres,
)
from cafeterias_api.repositories.pedidos_gestor import (
    RepositorioPedidosGestorPostgres,
)
from cafeterias_api.repositories.perfil import (
    RepositorioPerfilPostgres,
)
from cafeterias_api.repositories.permisos import (
    RepositorioPermisosPostgres,
)
from cafeterias_api.repositories.postgresql import (
    RepositorioAlimentosPostgres,
    RepositorioOrganizacionPostgres,
)
from cafeterias_api.repositories.publicaciones_foro import (
    RepositorioPublicacionesForoPostgres,
)
from cafeterias_api.repositories.registro import RepositorioRegistroPostgres
from cafeterias_api.repositories.responsables import (
    RepositorioResponsablesPostgres,
)
from cafeterias_api.security.respuestas import (
    PersistenciaNoConfigurada,
)
from cafeterias_api.security.tokens import obtener_usuario_autenticado
from cafeterias_api.services.administracion import (
    ServicioAdministracionCatalogo,
)
from cafeterias_api.services.analisis_catalogo import ServicioAnalisisCatalogo
from cafeterias_api.services.autenticacion import ServicioAutenticacion
from cafeterias_api.services.catalogo import ServicioCatalogo
from cafeterias_api.services.categorias import ServicioCategorias
from cafeterias_api.services.estados_pedido import (
    ServicioEstadosPedido,
)
from cafeterias_api.services.foros import ServicioForos
from cafeterias_api.services.indicadores import ServicioIndicadores
from cafeterias_api.services.organizacion import ServicioOrganizacion
from cafeterias_api.services.pedidos import ServicioPedidos
from cafeterias_api.services.pedidos_gestor import ServicioPedidosGestor
from cafeterias_api.services.perfil import ServicioPerfil
from cafeterias_api.services.publicaciones_foro import (
    ServicioPublicacionesForo,
)
from cafeterias_api.services.registro import ServicioRegistro
from cafeterias_api.services.responsables import ServicioResponsables


def _origen_datos() -> tuple[str, str | None]:
    origen = os.getenv("CATALOGO_DATA_SOURCE", "demo").strip().lower()

    if origen not in {"demo", "postgres", "postgres_distribuido"}:
        raise ValueError(
            "CATALOGO_DATA_SOURCE debe ser demo, postgres "
            "o postgres_distribuido"
        )

    if origen == "postgres_distribuido":
        return "postgres", obtener_dsn("DATABASE_URL_N0")

    if origen == "postgres":
        return origen, obtener_dsn("DATABASE_URL")

    return origen, None


def crear_servicio_catalogo() -> ServicioCatalogo:
    origen, dsn = _origen_datos()
    if origen == "postgres":
        if not dsn:
            raise PersistenciaNoConfigurada(
                "DATABASE_URL es obligatoria para iniciar sesion"
            )
        return ServicioCatalogo(RepositorioAlimentosPostgres(dsn))

    productos_demo = [
        Alimento(1, 10, 1, "Sandwich de prueba", Decimal("45.00")),
        Alimento(2, 10, 1, "Agua de prueba", Decimal("18.00")),
        Alimento(1, 20, 2, "Ensalada de prueba", Decimal("55.00")),
    ]
    return ServicioCatalogo(RepositorioAlimentosEnMemoria(productos_demo))


def crear_servicio_organizacion() -> ServicioOrganizacion:
    origen, dsn = _origen_datos()
    if origen == "postgres":
        if not dsn:
            raise PersistenciaNoConfigurada(
                "DATABASE_URL es obligatoria para iniciar sesion"
            )
        return ServicioOrganizacion(RepositorioOrganizacionPostgres(dsn))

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
    return ServicioOrganizacion(
        RepositorioOrganizacionEnMemoria(
            campus=campus_demo,
            cafeterias=cafeterias_demo,
            establecimientos=establecimientos_demo,
        )
    )

def crear_servicio_autenticacion() -> ServicioAutenticacion:
    dsn = os.getenv("DATABASE_URL_AUTH")

    if not dsn:
        raise PersistenciaNoConfigurada(
            "DATABASE_URL_AUTH es obligatoria para iniciar sesion"
        )

    return ServicioAutenticacion(
        RepositorioCredencialesPostgres(dsn)
    )

def crear_servicio_administracion(
    id_usuario: Annotated[
        UUID,
        Depends(obtener_usuario_autenticado),
    ],
) -> ServicioAdministracionCatalogo:
    """Construir el servicio para el usuario autenticado."""

    dsn = os.getenv("DATABASE_URL_WRITE")

    if not dsn:
        raise PersistenciaNoConfigurada(
            "DATABASE_URL_WRITE es obligatoria para administrar el catalogo"
        )

    repositorio = RepositorioAdministracionPostgres(
        dsn,
        id_usuario=id_usuario,
    )

    permisos = RepositorioPermisosPostgres(dsn)

    return ServicioAdministracionCatalogo(
        repositorio,
        permisos,
    )


def crear_servicio_categorias() -> ServicioCategorias:
    """Seleccionar categorias demo o PostgreSQL."""

    origen, dsn = _origen_datos()

    if origen == "postgres":
        if not dsn:
            raise PersistenciaNoConfigurada(
                "DATABASE_URL es obligatoria para iniciar sesion"
            )

        return ServicioCategorias(
            RepositorioCategoriasPostgres(dsn)
        )

    categorias_demo = [
        Categoria(
            id_categoria=UUID(
                "40000000-0000-4000-8000-000000000101"
            ),
            nombre="Categoria DEMO",
        )
    ]

    return ServicioCategorias(
        RepositorioCategoriasEnMemoria(
            categorias_demo
        )
    )


def crear_servicio_pedidos() -> ServicioPedidos:
    """Seleccionar persistencia local o distribuida."""

    if modo_distribuido():
        return ServicioPedidos(
            RepositorioPedidosDistribuido()
        )

    dsn = obtener_dsn("DATABASE_URL_PEDIDOS")

    return ServicioPedidos(
        RepositorioPedidosPostgres(dsn)
    )

def crear_servicio_estados_pedido() -> ServicioEstadosPedido:
    """Seleccionar escritura local o distribuida."""

    if modo_distribuido():
        return ServicioEstadosPedido(
            RepositorioEstadosPedidoDistribuido()
        )

    dsn = obtener_dsn("DATABASE_URL_WRITE")

    return ServicioEstadosPedido(
        RepositorioEstadosPedidoPostgres(dsn)
    )

def crear_servicio_perfil() -> ServicioPerfil:
    """Consultar el perfil mediante la conexion de autenticacion."""

    dsn = os.getenv("DATABASE_URL_AUTH")

    if not dsn:
        raise PersistenciaNoConfigurada(
            "DATABASE_URL_AUTH es obligatoria para consultar el perfil"
        )

    return ServicioPerfil(
        RepositorioPerfilPostgres(dsn)
    )

def crear_servicio_foros() -> ServicioForos:
    """Construir el servicio de foros PostgreSQL."""

    dsn = os.getenv("DATABASE_URL_FOROS")

    if not dsn:
        raise PersistenciaNoConfigurada(
            "DATABASE_URL_FOROS es obligatoria para consultar foros"
        )

    return ServicioForos(
        RepositorioForosPostgres(dsn)
    )

def crear_servicio_publicaciones_foro() -> ServicioPublicacionesForo:
    """Construir el servicio de escritura de foros."""

    dsn = os.getenv("DATABASE_URL_FOROS_WRITE")

    if not dsn:
        raise PersistenciaNoConfigurada(
            "DATABASE_URL_FOROS_WRITE es obligatoria para publicar"
        )

    return ServicioPublicacionesForo(
        RepositorioPublicacionesForoPostgres(dsn)
    )

def crear_servicio_registro() -> ServicioRegistro:
    """Crear servicio con una cuenta SQL restringida."""

    dsn = os.getenv("DATABASE_URL_REGISTRO")

    if not dsn:
        raise PersistenciaNoConfigurada(
            "DATABASE_URL_REGISTRO es obligatoria para registrarse"
        )

    return ServicioRegistro(
        RepositorioRegistroPostgres(dsn)
    )

def crear_servicio_responsables() -> ServicioResponsables:
    """Usar exclusivamente la cuenta SQL de responsables."""

    dsn = os.getenv("DATABASE_URL_RESPONSABLES")

    if not dsn:
        raise PersistenciaNoConfigurada(
            "DATABASE_URL_RESPONSABLES es obligatoria "
            "para administrar responsables"
        )

    return ServicioResponsables(
        RepositorioResponsablesPostgres(dsn)
    )

def crear_servicio_indicadores() -> ServicioIndicadores:

    if modo_distribuido():
        return ServicioIndicadores(
            RepositorioIndicadoresDistribuido()
        )

    dsn = obtener_dsn("DATABASE_URL_INDICADORES")

    return ServicioIndicadores(
        RepositorioIndicadoresPostgres(dsn)
    )

def crear_servicio_pedidos_gestor() -> ServicioPedidosGestor:

    if modo_distribuido():
        return ServicioPedidosGestor(
            RepositorioPedidosGestorDistribuido()
        )
    dsn = obtener_dsn("DATABASE_URL_INDICADORES")

    return ServicioPedidosGestor(
        RepositorioPedidosGestorPostgres(dsn)
    )

def crear_servicio_analisis_catalogo() -> ServicioAnalisisCatalogo:
    """Preparar el analisis global con datos reales y roles de solo lectura."""
    catalogo = os.getenv("DATABASE_URL")
    permisos = os.getenv("DATABASE_URL_INDICADORES")
    if not catalogo or not permisos or _origen_datos()[0] != "postgres":
        raise PersistenciaNoConfigurada(
            "Analisis del catalogo requiere PostgreSQL configurado"
        )
    return ServicioAnalisisCatalogo(
        RepositorioOrganizacionPostgres(catalogo),
        RepositorioAlimentosPostgres(catalogo),
        RepositorioPermisosAnalisisPostgres(permisos),
    )
