from fastapi.testclient import TestClient

from cafeterias_api.main import app

cliente = TestClient(app)


def test_listar_campus() -> None:
    respuesta = cliente.get("/api/v1/campus")

    assert respuesta.status_code == 200
    assert len(respuesta.json()) == 2
    assert respuesta.json()[0]["id_campus"] == 1


def test_listar_cafeterias() -> None:
    respuesta = cliente.get("/api/v1/cafeterias")

    assert respuesta.status_code == 200
    assert len(respuesta.json()) == 2


def test_filtrar_cafeterias_por_campus() -> None:
    respuesta = cliente.get("/api/v1/cafeterias?id_campus=1")

    assert respuesta.status_code == 200
    assert len(respuesta.json()) == 1
    assert respuesta.json()[0]["id_cafeteria"] == 100


def test_listar_establecimientos() -> None:
    respuesta = cliente.get("/api/v1/establecimientos")

    assert respuesta.status_code == 200
    assert len(respuesta.json()) == 2


def test_filtrar_establecimientos_por_campus() -> None:
    respuesta = cliente.get(
        "/api/v1/establecimientos",
        params={"id_campus": 2},
    )

    assert respuesta.status_code == 200
    assert len(respuesta.json()) == 1
    assert respuesta.json()[0]["id_establecimiento"] == 20


def test_no_mezclar_campus_y_cafeteria() -> None:
    respuesta = cliente.get(
        "/api/v1/establecimientos",
        params={"id_campus": 1, "id_cafeteria": 200},
    )

    assert respuesta.status_code == 200
    assert respuesta.json() == []


def test_rechazar_id_campus_invalido() -> None:
    respuesta = cliente.get("/api/v1/cafeterias?id_campus=-1")

    assert respuesta.status_code == 422


def test_rechazar_id_cafeteria_invalido() -> None:
    respuesta = cliente.get(
        "/api/v1/establecimientos?id_cafeteria=0"
    )

    assert respuesta.status_code == 422


def test_openapi_incluye_organizacion() -> None:
    respuesta = cliente.get("/openapi.json")

    assert respuesta.status_code == 200

    rutas = respuesta.json()["paths"]

    assert "/api/v1/campus" in rutas
    assert "/api/v1/cafeterias" in rutas
    assert "/api/v1/establecimientos" in rutas