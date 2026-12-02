
"""Pruebas HTTP de subida y lectura de imagenes."""

from datetime import UTC, datetime, timedelta
from io import BytesIO
from unittest.mock import Mock
from uuid import UUID

import jwt
import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient
from PIL import Image
from psycopg.errors import SerializationFailure

from cafeterias_api.dependencies import crear_servicio_administracion
from cafeterias_api.domain.excepciones import (
    PermisoDenegado,
    ProductoNoEncontrado,
)
from cafeterias_api.main import app
from cafeterias_api.security.cors import configurar_cors
from cafeterias_api.security.tokens import AUDIENCIA, EMISOR
from cafeterias_api.services.administracion import (
    ServicioAdministracionCatalogo,
)
from cafeterias_api.services.imagenes import (
    MAX_BYTES,
    ImagenDimensionesInvalidas,
    ImagenNoAdmitida,
)

CLAVE = "clave-de-pruebas-imagenes-2026-1234567890123456"

ACTOR = UUID("30000000-0000-4000-8000-000000000101")
ESTABLECIMIENTO = UUID("20000000-0000-4000-8000-000000000101")
PRODUCTO = UUID("50000000-0000-4000-8000-000000000101")

RUTA = (
    f"/api/v1/admin/establecimientos/{ESTABLECIMIENTO}"
    f"/productos/{PRODUCTO}/imagen"
)

URL = "/media/productos/" + "a" * 32 + ".webp"


def token_valido() -> str:
    ahora = datetime.now(UTC)

    return jwt.encode(
        {
            "sub": str(ACTOR),
            "iss": EMISOR,
            "aud": AUDIENCIA,
            "iat": ahora,
            "exp": ahora + timedelta(minutes=5),
        },
        CLAVE,
        algorithm="HS256",
    )


def cabeceras() -> dict[str, str]:
    return {
        "Authorization": f"Bearer {token_valido()}",
    }


def archivo_png() -> tuple[str, bytes, str]:
    salida = BytesIO()

    Image.new("RGB", (20, 20), "green").save(
        salida, format="PNG"
    )

    return ("producto.png", salida.getvalue(), "image/png")


@pytest.fixture
def entorno(monkeypatch):
    monkeypatch.setenv("CAFETERIAS_JWT_SECRET", CLAVE)

    servicio = Mock(spec=ServicioAdministracionCatalogo)
    servicio.subir_imagen_producto.return_value = URL

    app.dependency_overrides[crear_servicio_administracion] = (
        lambda: servicio
    )

    try:
        yield TestClient(app), servicio
    finally:
        app.dependency_overrides.pop(
            crear_servicio_administracion,
            None,
        )


def test_subida_exitosa(entorno):
    cliente, servicio = entorno

    respuesta = cliente.post(
        RUTA,
        headers=cabeceras(),
        files={"imagen": archivo_png()},
    )

    assert respuesta.status_code == 200
    assert respuesta.json() == {"imagen_url": URL}

    argumentos = servicio.subir_imagen_producto.call_args.kwargs

    assert argumentos["id_usuario"] == ACTOR
    assert argumentos["id_establecimiento"] == ESTABLECIMIENTO
    assert argumentos["id_producto"] == PRODUCTO
    assert argumentos["tipo_declarado"] == "image/png"
    assert argumentos["contenido"] == archivo_png()[1]


def test_exigir_jwt(entorno):
    cliente, servicio = entorno

    respuesta = cliente.post(
        RUTA,
        files={"imagen": archivo_png()},
    )

    assert respuesta.status_code == 401
    servicio.subir_imagen_producto.assert_not_called()


def test_rechazar_jwt_invalido(entorno):
    cliente, servicio = entorno

    respuesta = cliente.post(
        RUTA,
        headers={"Authorization": "Bearer token-falso"},
        files={"imagen": archivo_png()},
    )

    assert respuesta.status_code == 401
    servicio.subir_imagen_producto.assert_not_called()


def test_rechazar_gestor_no_autorizado(entorno):
    cliente, servicio = entorno

    servicio.subir_imagen_producto.side_effect = PermisoDenegado(
        "No autorizado"
    )

    respuesta = cliente.post(
        RUTA,
        headers=cabeceras(),
        files={"imagen": archivo_png()},
    )

    assert respuesta.status_code == 403


def test_rechazar_producto_ajeno_o_compartido(entorno):
    cliente, servicio = entorno

    servicio.subir_imagen_producto.side_effect = (
        ProductoNoEncontrado("Producto no editable")
    )

    respuesta = cliente.post(
        RUTA,
        headers=cabeceras(),
        files={"imagen": archivo_png()},
    )

    assert respuesta.status_code == 404


def test_rechazar_archivo_demasiado_grande(entorno):
    cliente, servicio = entorno

    respuesta = cliente.post(
        RUTA,
        headers=cabeceras(),
        files={
            "imagen": (
                "grande.png",
                b"x" * (MAX_BYTES + 1),
                "image/png",
            )
        },
    )

    assert respuesta.status_code == 413
    servicio.subir_imagen_producto.assert_not_called()


def test_rechazar_formato_invalido(entorno):
    cliente, servicio = entorno

    servicio.subir_imagen_producto.side_effect = ImagenNoAdmitida(
        "Contenido no valido"
    )

    respuesta = cliente.post(
        RUTA,
        headers=cabeceras(),
        files={"imagen": archivo_png()},
    )

    assert respuesta.status_code == 415
    assert "Contenido no valido" not in respuesta.text


def test_rechazar_dimensiones_invalidas(entorno):
    cliente, servicio = entorno

    servicio.subir_imagen_producto.side_effect = (
        ImagenDimensionesInvalidas("Demasiados pixeles")
    )

    respuesta = cliente.post(
        RUTA,
        headers=cabeceras(),
        files={"imagen": archivo_png()},
    )

    assert respuesta.status_code == 422


def test_rechazar_archivo_ausente(entorno):
    cliente, servicio = entorno

    respuesta = cliente.post(
        RUTA,
        headers=cabeceras(),
    )

    assert respuesta.status_code == 422
    servicio.subir_imagen_producto.assert_not_called()


def test_conflicto_postgresql(entorno):
    cliente, servicio = entorno

    servicio.subir_imagen_producto.side_effect = (
        SerializationFailure("Detalle interno PostgreSQL")
    )

    respuesta = cliente.post(
        RUTA,
        headers=cabeceras(),
        files={"imagen": archivo_png()},
    )

    assert respuesta.status_code == 503
    assert respuesta.headers["retry-after"] == "1"
    assert "Detalle interno" not in respuesta.text


def test_archivo_publico(monkeypatch, tmp_path):
    monkeypatch.setenv(
        "CAFETERIAS_UPLOAD_DIR",
        str(tmp_path),
    )

    contenido = BytesIO()
    Image.new("RGB", (10, 10), "red").save(
        contenido, format="WEBP"
    )

    (tmp_path / URL.rsplit("/", 1)[-1]).write_bytes(
        contenido.getvalue()
    )

    cliente = TestClient(app)
    respuesta = cliente.get(URL)

    assert respuesta.status_code == 200
    assert respuesta.headers["content-type"].startswith(
        "image/webp"
    )
    assert respuesta.content == contenido.getvalue()
    assert respuesta.headers["x-content-type-options"] == "nosniff"


def test_archivo_inexistente(monkeypatch, tmp_path):
    monkeypatch.setenv(
        "CAFETERIAS_UPLOAD_DIR",
        str(tmp_path),
    )

    respuesta = TestClient(app).get(URL)

    assert respuesta.status_code == 404


def test_rechazar_nombre_inseguro():
    respuesta = TestClient(app).get(
        "/media/productos/archivo-no-autorizado.webp"
    )

    assert respuesta.status_code == 404


def test_endpoint_aparece_en_openapi(entorno):
    cliente, _ = entorno

    ruta_documentada = (
        "/api/v1/admin/establecimientos/{id_establecimiento}"
        "/productos/{id_producto}/imagen"
    )

    respuesta = cliente.get("/openapi.json")

    assert respuesta.status_code == 200
    assert "post" in respuesta.json()["paths"][ruta_documentada]


def test_cors_flutter_web(monkeypatch):
    monkeypatch.setenv(
        "CAFETERIAS_CORS_ORIGINS",
        "http://localhost:8080",
    )

    aplicacion = FastAPI()
    configurar_cors(aplicacion)

    @aplicacion.get("/prueba")
    def prueba():
        return {"ok": True}

    cliente = TestClient(aplicacion)

    respuesta = cliente.get(
        "/prueba",
        headers={"Origin": "http://localhost:8080"},
    )

    assert respuesta.status_code == 200
    assert respuesta.headers["access-control-allow-origin"] == (
        "http://localhost:8080"
    )


def test_preflight_cors_flutter(monkeypatch):
    monkeypatch.setenv(
        "CAFETERIAS_CORS_ORIGINS",
        "http://localhost:8080",
    )

    aplicacion = FastAPI()
    configurar_cors(aplicacion)

    cliente = TestClient(aplicacion)

    respuesta = cliente.options(
        "/api/v1/admin/productos",
        headers={
            "Origin": "http://localhost:8080",
            "Access-Control-Request-Method": "POST",
            "Access-Control-Request-Headers": (
                "authorization,content-type"
            ),
        },
    )

    assert respuesta.status_code == 200
    assert respuesta.headers["access-control-allow-origin"] == (
        "http://localhost:8080"
    )
