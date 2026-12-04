"""Contrato OpenAPI final de pedidos, pagos e indicadores (sin base externa)."""

import pytest

from cafeterias_api.main import app


@pytest.mark.parametrize(
    ("ruta", "metodo"),
    [
        ("/api/v1/pedidos", "post"),
        ("/api/v1/pedidos/mios", "get"),
        ("/api/v1/pedidos/{id_pedido}", "get"),
        ("/api/v1/admin/pedidos/{id_pedido}/estado", "patch"),
        ("/api/v1/admin/establecimientos/{id_establecimiento}/pedidos", "get"),
        ("/api/v1/admin/establecimientos/{id_establecimiento}/indicadores", "get"),
        ("/health", "get"),
        ("/ready", "get"),
    ],
)
def test_rutas_de_pedidos_y_operacion_final_publicadas(
    ruta: str, metodo: str
) -> None:
    contrato = app.openapi()
    assert metodo in contrato["paths"][ruta]


def test_metodos_de_pago_simulados_en_esquema_openapi() -> None:
    esquema = app.openapi()["components"]["schemas"]["PedidoCrearSolicitud"]
    propiedad = esquema["properties"]["metodo_pago"]
    assert set(propiedad["enum"]) == {"EFECTIVO", "TARJETA_SIMULADA"}
    assert propiedad["default"] == "EFECTIVO"


@pytest.mark.parametrize(
    ("ruta", "metodo"),
    [
        ("/api/v1/pedidos", "post"),
        ("/api/v1/pedidos/mios", "get"),
        ("/api/v1/pedidos/{id_pedido}", "get"),
        ("/api/v1/admin/pedidos/{id_pedido}/estado", "patch"),
        ("/api/v1/admin/establecimientos/{id_establecimiento}/pedidos", "get"),
        ("/api/v1/admin/establecimientos/{id_establecimiento}/indicadores", "get"),
    ],
)
def test_endpoints_de_pedidos_requieren_bearer(
    ruta: str, metodo: str
) -> None:
    operacion = app.openapi()["paths"][ruta][metodo]
    seguridad = operacion.get("security", [])
    assert any("HTTPBearer" in elemento for elemento in seguridad)
