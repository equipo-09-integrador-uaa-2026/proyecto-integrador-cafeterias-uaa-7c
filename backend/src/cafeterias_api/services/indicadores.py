"""Preparación de series cronológicas para gráficos del gestor Flutter."""

from collections.abc import Callable
from datetime import datetime, time, timedelta
from typing import Protocol
from uuid import UUID
from zoneinfo import ZoneInfo

ZONA = ZoneInfo("America/Mexico_City")


class RepositorioIndicadores(Protocol):
    def consultar(
        self,
        *,
        id_actor: UUID,
        id_establecimiento: UUID,
        inicio: datetime,
        fin_exclusivo: datetime,
    ) -> tuple[list[dict], list[dict]]: ...


class ServicioIndicadores:
    def __init__(
        self,
        repositorio: RepositorioIndicadores,
        *,
        reloj: Callable[[], datetime] | None = None,
    ) -> None:
        self._repositorio = repositorio
        self._reloj = reloj or (lambda: datetime.now(ZONA))

    def obtener(
        self,
        *,
        id_actor: UUID,
        id_establecimiento: UUID,
    ) -> dict:
        hoy = self._reloj().astimezone(ZONA).date()
        desde = hoy - timedelta(days=6)
        inicio = datetime.combine(desde, time.min, tzinfo=ZONA)
        fin_exclusivo = datetime.combine(
            hoy + timedelta(days=1), time.min, tzinfo=ZONA
        )
        filas_dias, filas_productos = self._repositorio.consultar(
            id_actor=id_actor,
            id_establecimiento=id_establecimiento,
            inicio=inicio,
            fin_exclusivo=fin_exclusivo,
        )
        conteos = {fila["fecha"]: int(fila["cantidad"]) for fila in filas_dias}
        dias = [
            {
                "fecha": desde + timedelta(days=indice),
                "cantidad": conteos.get(desde + timedelta(days=indice), 0),
            }
            for indice in range(7)
        ]
        productos = [
            {
                "id_producto": fila["id_producto"],
                "nombre": fila["nombre"],
                "unidades_vendidas": int(fila["unidades_vendidas"]),
            }
            for fila in filas_productos
        ]
        return {
            "id_establecimiento": id_establecimiento,
            "periodo": {
                "desde": desde,
                "hasta": hoy,
                "zona_horaria": "America/Mexico_City",
            },
            "pedidos_por_dia": dias,
            "productos_mas_vendidos": productos,
        }
