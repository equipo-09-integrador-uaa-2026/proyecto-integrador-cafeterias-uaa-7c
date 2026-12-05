"""Las graficas se generan con datos del catalogo despues de autorizar."""

import base64
from decimal import Decimal
from unittest.mock import Mock
from uuid import UUID

import pytest

from cafeterias_api.domain.excepciones import PermisoDenegado
from cafeterias_api.domain.models import Alimento, Campus, Establecimiento
from cafeterias_api.services.analisis_catalogo import ServicioAnalisisCatalogo

ACTOR = UUID("30000000-0000-4000-8000-000000000101")
ESTABLECIMIENTO = UUID("20000000-0000-4000-8000-000000000101")
CAFETERIA = UUID("10000000-0000-4000-8000-000000000101")
PRODUCTO = UUID("50000000-0000-4000-8000-000000000101")


def test_no_autorizado_no_lee_el_catalogo() -> None:
    organizacion = Mock()
    alimentos = Mock()
    permisos = Mock()
    permisos.es_admin_general.return_value = False
    servicio = ServicioAnalisisCatalogo(organizacion, alimentos, permisos)

    with pytest.raises(PermisoDenegado):
        servicio.obtener(id_actor=ACTOR)

    permisos.es_admin_general.assert_called_once_with(ACTOR)
    organizacion.listar_campus.assert_not_called()
    organizacion.listar_establecimientos.assert_not_called()
    alimentos.listar.assert_not_called()


def test_autorizado_obtiene_tres_png_validos() -> None:
    organizacion = Mock()
    organizacion.listar_campus.return_value = [Campus(1, "Central")]
    organizacion.listar_establecimientos.return_value = [
        Establecimiento(ESTABLECIMIENTO, CAFETERIA, 1, "Comedor")
    ]
    alimentos = Mock()
    alimentos.listar.return_value = [
        Alimento(PRODUCTO, ESTABLECIMIENTO, 1, "Molletes", Decimal("35.50"))
    ]
    permisos = Mock()
    permisos.es_admin_general.return_value = True

    resultado = ServicioAnalisisCatalogo(
        organizacion, alimentos, permisos
    ).obtener(id_actor=ACTOR)

    assert resultado["total_campus"] == 1
    assert resultado["total_establecimientos_activos"] == 1
    assert resultado["total_productos_menu"] == 1
    assert set(resultado["graficas"]) == {
        "establecimientos_por_campus",
        "disponibilidad_menu_por_campus",
        "precio_promedio_por_campus",
    }
    for cadena in resultado["graficas"].values():
        assert base64.b64decode(cadena).startswith(b"\x89PNG\r\n\x1a\n")