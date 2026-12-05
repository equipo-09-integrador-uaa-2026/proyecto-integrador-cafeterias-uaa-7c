"""INT-06: servir exclusivamente los cinco PNG base autorizados."""

from fastapi.testclient import TestClient
from PIL import Image

from cafeterias_api.main import app
from cafeterias_api.routers import imagenes


def test_imagenes_base_png(monkeypatch, tmp_path):
    monkeypatch.setattr(imagenes, "DIRECTORIO_IMAGENES_BASE", tmp_path)
    cliente = TestClient(app)
    nombres = {"cafe.png", "postre.png", "refresco.png", "comida.png", "combo.png"}
    for nombre in nombres:
        Image.new("RGB", (10, 10), "red").save(tmp_path / nombre)
        respuesta = cliente.get(f"/media/productos/{nombre}")
        assert respuesta.status_code == 200
        assert respuesta.headers["content-type"].startswith("image/png")
        assert respuesta.headers["x-content-type-options"] == "nosniff"
        assert respuesta.content == (tmp_path / nombre).read_bytes()

    Image.new("RGB", (10, 10), "red").save(tmp_path / "otro.png")
    assert cliente.get("/media/productos/otro.png").status_code == 404
    (tmp_path / "cafe.png").unlink()
    assert cliente.get("/media/productos/cafe.png").status_code == 404
