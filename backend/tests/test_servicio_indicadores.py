"""Pruebas puras de periodos, conteos y productos del servicio."""

from datetime import date, datetime
from unittest.mock import Mock
from uuid import UUID
from zoneinfo import ZoneInfo

from cafeterias_api.services.indicadores import ServicioIndicadores

ACTOR = UUID("30000000-0000-4000-8000-000000000101")
ESTABLECIMIENTO = UUID("20000000-0000-4000-8000-000000000101")
PRODUCTO = UUID("50000000-0000-4000-8000-000000000101")


def test_serie_completa_y_ventas_entregadas():
    repositorio = Mock()
    repositorio.consultar.return_value = (
        [{"fecha": date(2026, 12, 1), "cantidad": 2}],
        [{"id_producto": PRODUCTO, "nombre": "Molletes", "unidades_vendidas": 4}],
    )
    servicio = ServicioIndicadores(
        repositorio,
        reloj=lambda: datetime(2026, 12, 2, 18, 0, tzinfo=ZoneInfo("America/Mexico_City")),
    )
    resultado = servicio.obtener(id_actor=ACTOR, id_establecimiento=ESTABLECIMIENTO)
    dias = resultado["pedidos_por_dia"]
    assert len(dias) == 7
    assert dias[0] == {"fecha": date(2026, 11, 26), "cantidad": 0}
    assert dias[-2] == {"fecha": date(2026, 12, 1), "cantidad": 2}
    assert dias[-1] == {"fecha": date(2026, 12, 2), "cantidad": 0}
    assert resultado["productos_mas_vendidos"][0]["unidades_vendidas"] == 4
    args = repositorio.consultar.call_args.kwargs
    assert args["id_actor"] == ACTOR
    assert args["id_establecimiento"] == ESTABLECIMIENTO
    assert args["inicio"].date() == date(2026, 11, 26)
    assert args["fin_exclusivo"].date() == date(2026, 12, 3)


def test_sin_pedidos_devuelve_ceros():
    repo = Mock()
    repo.consultar.return_value = ([], [])
    servicio = ServicioIndicadores(
        repo,
        reloj=lambda: datetime(2026, 12, 2, tzinfo=ZoneInfo("America/Mexico_City")),
    )
    resultado = servicio.obtener(id_actor=ACTOR, id_establecimiento=ESTABLECIMIENTO)
    assert len(resultado["pedidos_por_dia"]) == 7
    assert all(dia["cantidad"] == 0 for dia in resultado["pedidos_por_dia"])
    assert resultado["productos_mas_vendidos"] == []
