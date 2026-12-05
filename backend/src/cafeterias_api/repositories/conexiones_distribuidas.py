"""Resolución de conexiones PostgreSQL distribuidas para INT-04."""

import os
from uuid import UUID

import psycopg
from psycopg.rows import dict_row

from cafeterias_api.domain.excepciones import (
    EstablecimientoNoDisponible,
)
from cafeterias_api.security.respuestas import (
    PersistenciaNoConfigurada,
)


def modo_distribuido() -> bool:
    return (
        os.getenv("CATALOGO_DATA_SOURCE", "demo").strip().lower()
        == "postgres_distribuido"
    )


def obtener_dsn(variable: str) -> str:
    dsn = os.getenv(variable)

    if not dsn:
        raise PersistenciaNoConfigurada(
            f"{variable} es obligatoria para esta operación"
        )

    return dsn


def obtener_dsn_fragmento(variable: str, nodo: str) -> str:
    if nodo not in {"N1", "N2", "N3"}:
        raise PersistenciaNoConfigurada(
            "Nodo transaccional no autorizado"
        )

    return obtener_dsn(f"{variable}_{nodo}")


def resolver_nodo_establecimiento(
    id_establecimiento: UUID,
) -> str:
    """Consultar el directorio de fragmentos en N0."""

    dsn = obtener_dsn("DATABASE_URL_N0")

    consulta = """
        SELECT d.nodo
        FROM establecimiento AS e
        JOIN cafeteria AS c
            ON c.id_cafeteria = e.id_cafeteria
        LEFT JOIN directorio_fragmentos AS d
            ON d.id_campus = c.id_campus
            AND d.tabla_logica = 'pedido'
        WHERE e.id_establecimiento = %s
            AND e.activo = TRUE
    """

    with (
        psycopg.connect(dsn, row_factory=dict_row) as conexion,
        conexion.cursor() as cursor,
    ):
        cursor.execute(consulta, (id_establecimiento,))
        fila = cursor.fetchone()

    if fila is None:
        raise EstablecimientoNoDisponible(
            "Establecimiento no encontrado o inactivo"
        )

    nodo = fila["nodo"]

    if nodo not in {"N1", "N2", "N3"}:
        raise PersistenciaNoConfigurada(
            "No existe un fragmento autorizado para el campus"
        )

    return nodo