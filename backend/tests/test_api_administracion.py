
"""Pruebas HTTP de endpoints administrativos protegidos."""

from datetime import UTC, datetime, timedelta
from decimal import Decimal
from unittest.mock import MagicMock
from uuid import UUID

import jwt
import pytest
from fastapi.testclient import TestClient
from psycopg.errors import (
    ForeignKeyViolation,
    SerializationFailure,
    UniqueViolation,
)

from cafeterias_api.main import app
from cafeterias_api.security.tokens import AUDIENCIA, EMISOR

CLAVE = "clave-exclusivamente-de-pruebas-issue64-1234567890"
USUARIO = UUID("30000000-0000-4000-8000-000000000101")
ESTABLECIMIENTO = UUID("20000000-0000-4000-8000-000000000101")
CATEGORIA = UUID("40000000-0000-4000-8000-000000000101")
PRODUCTO = UUID("50000000-0000-4000-8000-000000000101")

BASE = "/api/v1/admin"


def token_valido() -> str:
    ahora = datetime.now(UTC)

    return jwt.encode(
        {
            "sub": str(USUARIO),
            "iss": EMISOR,
            "aud": AUDIENCIA,
            "iat": ahora,
            "exp": ahora + timedelta(minutes=5),
        },
        CLAVE,
        algorithm="HS256",
    )


def cabeceras() -> dict[str, str]:
    return {"Authorization": f"Bearer {token_valido()}"}


def datos_creacion() -> dict:
    return {
        "id_establecimiento": str(ESTABLECIMIENTO),
        "id_categoria": str(CATEGORIA),
        "nombre": "Molletes DEMO",
        "descripcion": "Producto sintetico",
        "ingredientes": ["Pan", "Queso"],
        "alergenos": "Leche",
        "precio_centavos": 3550,
        "disponible": True,
    }


def datos_edicion() -> dict:
    return {
        "id_categoria": str(CATEGORIA),
        "nombre": "Molletes editados",
        "descripcion": "Descripcion nueva",
        "ingredientes": ["Pan", "Frijoles"],
        "alergenos": "Leche",
    }


@pytest.fixture
def entorno(
    monkeypatch: pytest.MonkeyPatch,
) -> tuple[TestClient, MagicMock, MagicMock, list[UUID]]:
    monkeypatch.setenv("CAFETERIAS_JWT_SECRET", CLAVE)
    monkeypatch.setenv(
        "DATABASE_URL_WRITE",
        "postgresql://ejemplo.invalid/db",
    )

    repositorio = MagicMock()
    permisos = MagicMock()
    usuarios_construidos: list[UUID] = []

    repositorio.crear_producto.return_value = PRODUCTO
    repositorio.actualizar_menu.return_value = True
    repositorio.actualizar_producto.return_value = True
    permisos.puede_administrar.return_value = True

    def crear_repositorio(
        dsn: str,
        *,
        id_usuario: UUID,
    ) -> MagicMock:
        assert dsn == "postgresql://ejemplo.invalid/db"
        usuarios_construidos.append(id_usuario)
        return repositorio

    monkeypatch.setattr(
        "cafeterias_api.dependencies.RepositorioAdministracionPostgres",
        crear_repositorio,
    )
    monkeypatch.setattr(
        "cafeterias_api.dependencies.RepositorioPermisosPostgres",
        lambda dsn: permisos,
    )

    return TestClient(app), repositorio, permisos, usuarios_construidos


def test_crear_producto_autorizado(
    entorno: tuple[TestClient, MagicMock, MagicMock, list[UUID]],
) -> None:
    cliente, repositorio, permisos, usuarios = entorno

    respuesta = cliente.post(
        f"{BASE}/productos",
        headers=cabeceras(),
        json=datos_creacion(),
    )

    assert respuesta.status_code == 201
    assert respuesta.json() == {"id_producto": str(PRODUCTO)}
    assert usuarios == [USUARIO]

    permisos.puede_administrar.assert_called_once_with(
        USUARIO, ESTABLECIMIENTO
    )

    assert (
        repositorio.crear_producto.call_args.kwargs["precio"]
        == Decimal("35.50")
    )


def test_editar_producto_autorizado(
    entorno: tuple[TestClient, MagicMock, MagicMock, list[UUID]],
) -> None:
    cliente, repositorio, _, _ = entorno

    respuesta = cliente.put(
        f"{BASE}/establecimientos/{ESTABLECIMIENTO}/productos/{PRODUCTO}",
        headers=cabeceras(),
        json=datos_edicion(),
    )

    assert respuesta.status_code == 204
    assert respuesta.content == b""
    repositorio.actualizar_producto.assert_called_once()


def test_actualizar_menu_autorizado(
    entorno: tuple[TestClient, MagicMock, MagicMock, list[UUID]],
) -> None:
    cliente, repositorio, _, _ = entorno

    respuesta = cliente.patch(
        f"{BASE}/establecimientos/{ESTABLECIMIENTO}/productos/{PRODUCTO}/menu",
        headers=cabeceras(),
        json={"precio_centavos": 4200, "disponible": False},
    )

    assert respuesta.status_code == 204
    assert respuesta.content == b""

    assert (
        repositorio.actualizar_menu.call_args.kwargs["precio"]
        == Decimal(42)
    )


def test_rechazar_peticion_sin_token(
    entorno: tuple[TestClient, MagicMock, MagicMock, list[UUID]],
) -> None:
    cliente, repositorio, _, usuarios = entorno

    respuesta = cliente.post(
        f"{BASE}/productos",
        json=datos_creacion(),
    )

    assert respuesta.status_code == 401
    assert usuarios == []
    repositorio.crear_producto.assert_not_called()


def test_rechazar_token_invalido(
    entorno: tuple[TestClient, MagicMock, MagicMock, list[UUID]],
) -> None:
    cliente, repositorio, _, _ = entorno

    respuesta = cliente.post(
        f"{BASE}/productos",
        headers={"Authorization": "Bearer token-falso"},
        json=datos_creacion(),
    )

    assert respuesta.status_code == 401
    repositorio.crear_producto.assert_not_called()


@pytest.mark.parametrize(
    ("metodo", "ruta", "datos"),
    [
        ("POST", "/productos", datos_creacion()),
        (
            "PUT",
            f"/establecimientos/{ESTABLECIMIENTO}/productos/{PRODUCTO}",
            datos_edicion(),
        ),
        (
            "PATCH",
            f"/establecimientos/{ESTABLECIMIENTO}/productos/{PRODUCTO}/menu",
            {"disponible": False},
        ),
    ],
)
def test_rechazar_usuario_sin_permiso(
    entorno: tuple[TestClient, MagicMock, MagicMock, list[UUID]],
    metodo: str,
    ruta: str,
    datos: dict,
) -> None:
    cliente, repositorio, permisos, _ = entorno
    permisos.puede_administrar.return_value = False

    respuesta = cliente.request(
        metodo,
        f"{BASE}{ruta}",
        headers=cabeceras(),
        json=datos,
    )

    assert respuesta.status_code == 403
    repositorio.crear_producto.assert_not_called()
    repositorio.actualizar_producto.assert_not_called()
    repositorio.actualizar_menu.assert_not_called()


@pytest.mark.parametrize(
    "metodo",
    ["PUT", "PATCH"],
)
def test_producto_inexistente(
    entorno: tuple[TestClient, MagicMock, MagicMock, list[UUID]],
    metodo: str,
) -> None:
    cliente, repositorio, _, _ = entorno

    repositorio.actualizar_producto.return_value = False
    repositorio.actualizar_menu.return_value = False

    ruta = (
        f"{BASE}/establecimientos/{ESTABLECIMIENTO}"
        f"/productos/{PRODUCTO}"
    )

    if metodo == "PUT":
        datos = datos_edicion()
    else:
        ruta += "/menu"
        datos = {"disponible": False}

    respuesta = cliente.request(
        metodo,
        ruta,
        headers=cabeceras(),
        json=datos,
    )

    assert respuesta.status_code == 404


@pytest.mark.parametrize(
    ("error", "codigo"),
    [
        (ForeignKeyViolation("referencia invalida"), 422),
        (UniqueViolation("registro duplicado"), 409),
        (SerializationFailure("conflicto"), 503),
    ],
)
def test_errores_postgresql_controlados(
    entorno: tuple[TestClient, MagicMock, MagicMock, list[UUID]],
    error: Exception,
    codigo: int,
) -> None:
    cliente, repositorio, _, _ = entorno

    repositorio.crear_producto.side_effect = error

    respuesta = cliente.post(
        f"{BASE}/productos",
        headers=cabeceras(),
        json=datos_creacion(),
    )

    assert respuesta.status_code == codigo
    assert "referencia invalida" not in respuesta.text
    assert "registro duplicado" not in respuesta.text

    if codigo == 503:
        assert respuesta.headers["retry-after"] == "1"


def test_rechazar_precio_invalido(
    entorno: tuple[TestClient, MagicMock, MagicMock, list[UUID]],
) -> None:
    cliente, repositorio, _, _ = entorno

    datos = datos_creacion()
    datos["precio_centavos"] = -1

    respuesta = cliente.post(
        f"{BASE}/productos",
        headers=cabeceras(),
        json=datos,
    )

    assert respuesta.status_code == 422
    repositorio.crear_producto.assert_not_called()


def test_rechazar_uuid_invalido(
    entorno: tuple[TestClient, MagicMock, MagicMock, list[UUID]],
) -> None:
    cliente, repositorio, _, _ = entorno

    respuesta = cliente.put(
        f"{BASE}/establecimientos/uuid-invalido/productos/{PRODUCTO}",
        headers=cabeceras(),
        json=datos_edicion(),
    )

    assert respuesta.status_code == 422
    repositorio.actualizar_producto.assert_not_called()
