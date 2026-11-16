
from fastapi.testclient import TestClient

from cafeterias_api.main import app

cliente = TestClient(app)


def test_health_responde_correctamente() -> None:
    respuesta = cliente.get("/health")

    assert respuesta.status_code == 200
    assert respuesta.json()["estado"] == "ok"
    assert respuesta.json()["modo"] == "demostracion"
