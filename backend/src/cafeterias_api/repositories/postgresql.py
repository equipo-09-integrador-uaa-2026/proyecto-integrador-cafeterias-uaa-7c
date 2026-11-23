"""Repositorios de lectura para el esquema relacional PostgreSQL de Cafeterías UAA.

El esquema SQL de Ingeniería de Datos es la fuente de verdad. No crea tablas,
no escribe datos y no pretende ofrecer todavía enrutamiento entre nodos.
"""

from collections.abc import Sequence
from decimal import Decimal
from uuid import UUID

import psycopg
from psycopg.rows import dict_row

from cafeterias_api.domain.models import Alimento, Cafeteria, Campus, Establecimiento


class RepositorioOrganizacionPostgres:
    def __init__(self, dsn: str) -> None:
        self._dsn = dsn

    def listar_campus(self) -> list[Campus]:
        with (
            psycopg.connect(self._dsn, row_factory=dict_row) as conexion,
            conexion.cursor() as cursor,
        ):
            cursor.execute("SELECT id_campus, nombre FROM campus ORDER BY id_campus")
            filas = cursor.fetchall()
        return [Campus(id_campus=fila["id_campus"], nombre=fila["nombre"]) for fila in filas]

    def listar_cafeterias(self) -> list[Cafeteria]:
        consulta = """
            SELECT id_cafeteria, id_campus, nombre
            FROM cafeteria
            ORDER BY id_campus, nombre, id_cafeteria
        """
        with (
            psycopg.connect(self._dsn, row_factory=dict_row) as conexion,
            conexion.cursor() as cursor,
        ):
            cursor.execute(consulta)
            filas = cursor.fetchall()
        return [
            Cafeteria(fila["id_cafeteria"], fila["id_campus"], fila["nombre"])
            for fila in filas
        ]

    def listar_establecimientos(self) -> list[Establecimiento]:
        consulta = """
            SELECT e.id_establecimiento, e.id_cafeteria, c.id_campus, e.nombre
            FROM establecimiento AS e
            JOIN cafeteria AS c ON c.id_cafeteria = e.id_cafeteria
            WHERE e.activo = TRUE
            ORDER BY c.id_campus, e.nombre, e.id_establecimiento
        """
        with (
            psycopg.connect(self._dsn, row_factory=dict_row) as conexion,
            conexion.cursor() as cursor,
        ):
            cursor.execute(consulta)
            filas = cursor.fetchall()
        return [
            Establecimiento(
                fila["id_establecimiento"],
                fila["id_cafeteria"],
                fila["id_campus"],
                fila["nombre"],
            )
            for fila in filas
        ]


class RepositorioAlimentosPostgres:
    def __init__(self, dsn: str) -> None:
        self._dsn = dsn

    @staticmethod
    def _convertir_ingredientes(valor: str | None) -> tuple[str, ...]:
        # El esquema actual utiliza TEXT; conservamos los valores sin inventarlos.
        return tuple(item.strip() for item in (valor or "").split(",") if item.strip())

    @classmethod
    def _convertir_fila(cls, fila: dict) -> Alimento:
        precio: Decimal = fila["precio"]
        return Alimento(
            id_producto=fila["id_producto"],
            id_establecimiento=fila["id_establecimiento"],
            id_campus=fila["id_campus"],
            nombre=fila["nombre"],
            precio=precio,
            disponible=fila["disponible"],
            ingredientes=cls._convertir_ingredientes(fila["ingredientes"]),
            descripcion=fila["descripcion"] or "",
            alergenos=fila["alergenos"] or "",
            imagen_url=fila["imagen_url"],
        )

    def _consultar(self, filtros: Sequence[str] = (), parametros: tuple = ()) -> list[Alimento]:
        consulta = """
            SELECT p.id_producto, m.id_establecimiento, cf.id_campus,
                   p.nombre, p.descripcion, p.ingredientes, p.alergenos,
                   p.imagen_url, m.precio, m.disponible
            FROM menu AS m
            JOIN producto AS p ON p.id_producto = m.id_producto
            JOIN establecimiento AS e
              ON e.id_establecimiento = m.id_establecimiento
            JOIN cafeteria AS cf ON cf.id_cafeteria = e.id_cafeteria
            WHERE e.activo = TRUE
        """
        if filtros:
            consulta += " AND " + " AND ".join(filtros)
        consulta += " ORDER BY cf.id_campus, e.nombre, p.nombre, p.id_producto"
        with (
            psycopg.connect(self._dsn, row_factory=dict_row) as conexion,
            conexion.cursor() as cursor,
        ):
            cursor.execute(consulta, parametros)
            filas = cursor.fetchall()
        return [self._convertir_fila(fila) for fila in filas]

    def listar(self) -> list[Alimento]:
        return self._consultar()

    def obtener(
        self, id_campus: int, id_establecimiento: int | UUID, id_producto: int | UUID
    ) -> Alimento | None:
        if not isinstance(id_establecimiento, UUID) or not isinstance(id_producto, UUID):
            return None
        productos = self._consultar(
            ("cf.id_campus = %s", "m.id_establecimiento = %s", "p.id_producto = %s"),
            (id_campus, id_establecimiento, id_producto),
        )
        return productos[0] if productos else None
