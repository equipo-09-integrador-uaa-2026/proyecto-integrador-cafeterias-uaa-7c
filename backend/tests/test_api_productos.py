
from fastapi.testclient import TestClient

from cafeterias_api.main import app

cliente = TestClient(app)


def test_listar_productos() -> None:
    respuesta = cliente.get("/api/v1/productos")

    assert respuesta.status_code == 200
    assert len(respuesta.json()) == 3
    assert respuesta.json()[0]["precio_centavos"] == 4500


def test_filtrar_productos_por_campus() -> None:
    respuesta = cliente.get("/api/v1/productos?id_campus=1")

    assert respuesta.status_code == 200
    assert len(respuesta.json()) == 2


def test_filtrar_por_campus_y_establecimiento() -> None:
    respuesta = cliente.get(
        "/api/v1/productos",
        params={"id_campus": 2, "id_establecimiento": 20},
    )

    assert respuesta.status_code == 200
    assert len(respuesta.json()) == 1
    assert respuesta.json()[0]["nombre"] == "Ensalada de prueba"


def test_obtener_producto() -> None:
    respuesta = cliente.get(
        "/api/v1/productos/1",
        params={"id_campus": 1, "id_establecimiento": 10},
    )

    assert respuesta.status_code == 200
    assert respuesta.json()["nombre"] == "Sandwich de prueba"


def test_identificar_producto_de_otro_campus() -> None:
    respuesta = cliente.get(
        "/api/v1/productos/1",
        params={"id_campus": 2, "id_establecimiento": 20},
    )

    assert respuesta.status_code == 200
    assert respuesta.json()["nombre"] == "Ensalada de prueba"


def test_no_encontrar_producto_en_campus_incorrecto() -> None:
    respuesta = cliente.get(
        "/api/v1/productos/1",
        params={"id_campus": 1, "id_establecimiento": 20},
    )

    assert respuesta.status_code == 404


def test_faltan_parametros_obligatorios() -> None:
    respuesta = cliente.get("/api/v1/productos/1")

    assert respuesta.status_code == 422


def test_rechazar_campus_invalido() -> None:
    respuesta = cliente.get("/api/v1/productos?id_campus=0")

    assert respuesta.status_code == 422


def test_openapi_incluye_productos() -> None:
    respuesta = cliente.get("/openapi.json")

    assert respuesta.status_code == 200
    assert "/api/v1/productos" in respuesta.json()["paths"]
