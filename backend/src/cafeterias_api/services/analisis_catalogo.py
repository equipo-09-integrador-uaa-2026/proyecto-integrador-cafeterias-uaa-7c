"""Generar las tres graficas del catalogo con permiso de administrador general."""

import base64
from pathlib import Path
from tempfile import TemporaryDirectory
from typing import Protocol
from uuid import UUID

from cafeterias_api.domain.excepciones import PermisoDenegado
from cafeterias_api.etl.graficas_catalogo_postgresql import (
    analizar_catalogo,
    generar_graficas_catalogo,
)


class PermisosAnalisis(Protocol):
    def es_admin_general(self, id_usuario: UUID) -> bool: ...


class ServicioAnalisisCatalogo:
    """Reutilizar los repositorios del catalogo sin modificar datos."""

    def __init__(self, organizacion, alimentos, permisos: PermisosAnalisis) -> None:
        self._organizacion = organizacion
        self._alimentos = alimentos
        self._permisos = permisos

    def obtener(self, *, id_actor: UUID) -> dict:
        if not self._permisos.es_admin_general(id_actor):
            raise PermisoDenegado("Se requiere ADMIN_GENERAL")

        campus = self._organizacion.listar_campus()
        establecimientos = self._organizacion.listar_establecimientos()
        alimentos = self._alimentos.listar()
        resumen = analizar_catalogo(campus, establecimientos, alimentos)

        # El directorio temporal se limpia en cada peticion, incluso en Docker
        # con raiz de solo lectura: /tmp es un tmpfs en compose.yaml.
        with TemporaryDirectory(prefix="analisis-catalogo-") as carpeta:
            rutas = generar_graficas_catalogo(resumen, Path(carpeta))
            graficas = {
                ruta.stem: base64.b64encode(ruta.read_bytes()).decode("ascii")
                for ruta in rutas
            }

        return {
            "total_campus": len(campus),
            "total_establecimientos_activos": len(establecimientos),
            "total_productos_menu": len(alimentos),
            "graficas": graficas,
        }
